require "net/http"
require "json"

class ResumeAnalyzerService
  class AnalysisError < StandardError; end

  MAX_RESUME_CHARS = 3_000
  MAX_JOB_CHARS = 1_500
  OPEN_TIMEOUT = 15

  PROMPT_TEMPLATE = <<~PROMPT
    You are a resume analyst. Compare the resume to the job description.

    Return valid JSON only (no markdown). Required keys:
    - match_score: integer from 0 to 100 (how well the candidate fits the role)
    - matching_skills: array of skills/technologies found in BOTH resume and job description
    - missing_skills: array of important job requirements NOT found in the resume
    - strengths: array of resume strengths for this role
    - improvements: array of suggestions to better match the job
    - resume_summary: string, 2-3 sentence tailored summary for this job
    - interview_questions: array of exactly 5 questions

    Scoring guide: 90-100 excellent fit, 70-89 good fit, 50-69 partial fit, below 50 poor fit.
    Set match_score based on how many key requirements the resume meets.

    Resume:
    %{resume_text}

    Job Description:
    %{job_description}
  PROMPT

  def self.call(resume_text:, job_description:)
    new(resume_text: resume_text, job_description: job_description).call
  end

  def initialize(resume_text:, job_description:)
    @resume_text = resume_text
    @job_description = job_description
    @config = Rails.application.config.ollama
  end

  def call
    response_body = request_analysis
    parsed = parse_response(response_body)
    normalize_result(parsed)
  rescue AnalysisError
    raise
  rescue StandardError => e
    raise AnalysisError, friendly_error_message(e)
  end

  private

  def request_analysis
    uri = URI("#{@config.url}/api/generate")
    request = Net::HTTP::Post.new(uri)
    request["Content-Type"] = "application/json"
    request.body = {
      model: @config.model,
      prompt: format_prompt,
      stream: false,
      format: "json",
      keep_alive: "10m",
      options: {
        num_predict: 800,
        temperature: 0.2
      }
    }.to_json

    response = Net::HTTP.start(
      uri.hostname,
      uri.port,
      open_timeout: OPEN_TIMEOUT,
      read_timeout: @config.read_timeout,
      write_timeout: OPEN_TIMEOUT
    ) do |http|
      http.request(request)
    end

    unless response.is_a?(Net::HTTPSuccess)
      raise AnalysisError, "Ollama API returned #{response.code}: #{response.body}"
    end

    JSON.parse(response.body)
  rescue Errno::ECONNREFUSED, SocketError
    raise AnalysisError, "Could not connect to Ollama at #{@config.url}. Ensure Ollama is running."
  rescue Net::ReadTimeout, Net::OpenTimeout
    raise AnalysisError, timeout_message
  rescue JSON::ParserError
    raise AnalysisError, "Invalid response from Ollama API"
  end

  def timeout_message
    <<~MSG.squish
      Ollama took too long to respond (over #{@config.read_timeout / 60} minutes).
      Try restarting Ollama: sudo systemctl restart ollama
    MSG
  end

  def friendly_error_message(error)
    return timeout_message if error.is_a?(Net::ReadTimeout) || error.is_a?(Net::OpenTimeout)

    "AI analysis failed: #{error.message}"
  end

  def format_prompt
    PROMPT_TEMPLATE % {
      resume_text: truncate_text(@resume_text, MAX_RESUME_CHARS),
      job_description: truncate_text(@job_description, MAX_JOB_CHARS)
    }
  end

  def truncate_text(text, max_chars)
    return text if text.length <= max_chars

    "#{text[0, max_chars]}\n\n[Truncated for analysis]"
  end

  def parse_response(body)
    raw = body["response"].to_s
    raise AnalysisError, "Empty response from AI model" if raw.blank?

    JSON.parse(extract_json(raw))
  rescue JSON::ParserError
    raise AnalysisError, "AI returned invalid JSON. Please try again."
  end

  def extract_json(raw)
    raw.strip.sub(/\A```json\s*/i, "").sub(/\A```\s*/i, "").sub(/\s*```\z/, "")
  end

  def normalize_result(parsed)
    matching_skills = Array(parsed["matching_skills"]).map(&:to_s).reject(&:blank?)
    missing_skills = Array(parsed["missing_skills"]).map(&:to_s).reject(&:blank?)
    match_score = resolve_match_score(parsed["match_score"], matching_skills, missing_skills)

    {
      match_score: match_score,
      matching_skills: matching_skills,
      missing_skills: missing_skills,
      strengths: Array(parsed["strengths"]).map(&:to_s).reject(&:blank?).join("\n"),
      improvements: Array(parsed["improvements"]).map(&:to_s).reject(&:blank?).join("\n"),
      interview_questions: Array(parsed["interview_questions"]).map(&:to_s).reject(&:blank?).first(5),
      ai_response: parsed.merge("match_score" => match_score)
    }
  end

  def resolve_match_score(raw_score, matching_skills, missing_skills)
    score = extract_score(raw_score)
    return score if score.positive?

    estimate_score_from_skills(matching_skills, missing_skills)
  end

  def extract_score(value)
    return value.to_i.clamp(0, 100) if value.is_a?(Numeric)

    cleaned = value.to_s.strip.delete("%")
    return cleaned.to_i.clamp(0, 100) if cleaned.match?(/\A\d+(\.\d+)?\z/)

    0
  end

  def estimate_score_from_skills(matching_skills, missing_skills)
    match_count = matching_skills.size
    missing_count = missing_skills.size
    total = match_count + missing_count

    return 0 if total.zero?

    base = ((match_count.to_f / total) * 100).round
    base = [base, 70].max if missing_count.zero? && match_count >= 3
    base.clamp(0, 100)
  end
end
