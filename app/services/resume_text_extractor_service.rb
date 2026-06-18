require "pdf/reader"
require "docx"

class ResumeTextExtractorService
  class ExtractionError < StandardError; end

  def self.call(attachment)
    new(attachment).call
  end

  def initialize(attachment)
    @attachment = attachment
  end

  def call
    raise ExtractionError, "No resume file attached" unless @attachment.attached?

    text = case extension
           when "pdf" then extract_from_pdf
           when "docx" then extract_from_docx
           else
             raise ExtractionError, "Unsupported file type. Please upload a PDF or DOCX file."
           end

    cleaned = text.to_s.strip
    raise ExtractionError, "Could not extract text from the resume file" if cleaned.blank?

    cleaned
  end

  private

  def extension
    @attachment.filename.extension.to_s.downcase
  end

  def extract_from_pdf
    @attachment.open do |file|
      reader = PDF::Reader.new(file.path)
      reader.pages.map(&:text).join("\n")
    end
  rescue PDF::Reader::MalformedPDFError, PDF::Reader::UnsupportedFeatureError => e
    raise ExtractionError, "Failed to read PDF: #{e.message}"
  end

  def extract_from_docx
    text_parts = []
    @attachment.open do |file|
      doc = Docx::Document.open(file.path)
      doc.paragraphs.each { |paragraph| text_parts << paragraph.text }
    end
    text_parts.join("\n")
  rescue StandardError => e
    raise ExtractionError, "Failed to read DOCX: #{e.message}"
  end
end
