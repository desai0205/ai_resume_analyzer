class Analysis < ApplicationRecord
  has_one_attached :resume

  ALLOWED_CONTENT_TYPES = [
    "application/pdf",
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
  ].freeze

  ALLOWED_EXTENSIONS = %w[pdf docx].freeze

  validates :job_description, presence: true
  validates :resume, presence: true, on: :create
  validate :acceptable_resume, on: :create

  enum :status, {
    pending: "pending",
    processing: "processing",
    completed: "completed",
    failed: "failed"
  }, default: :pending

  def complete?
    completed?
  end

  def in_progress?
    pending? || processing?
  end

  def resume_summary
    ai_response&.dig("resume_summary")
  end

  def strengths_list
    parse_text_list(strengths)
  end

  def improvements_list
    parse_text_list(improvements)
  end

  def match_score_percentage
    match_score.to_i.clamp(0, 100)
  end

  private

  def acceptable_resume
    return unless resume.attached?

    unless ALLOWED_CONTENT_TYPES.include?(resume.content_type) ||
           ALLOWED_EXTENSIONS.include?(resume.filename.extension.downcase)
      errors.add(:resume, "must be a PDF or DOCX file")
    end
  end

  def parse_text_list(value)
    return [] if value.blank?

    if value.start_with?("[")
      JSON.parse(value)
    else
      value.split("\n").map(&:strip).reject(&:blank?)
    end
  rescue JSON::ParserError
    value.split("\n").map(&:strip).reject(&:blank?)
  end
end
