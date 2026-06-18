class AnalysisProcessorService
  class ProcessingError < StandardError; end

  def self.call(analysis)
    new(analysis).call
  end

  def initialize(analysis)
    @analysis = analysis
  end

  def call
    @analysis.update!(status: :processing)

    resume_text = ResumeTextExtractorService.call(@analysis.resume)
    @analysis.update!(resume_text: resume_text)

    result = ResumeAnalyzerService.call(
      resume_text: resume_text,
      job_description: @analysis.job_description
    )

    @analysis.update!(result.merge(status: :completed))
    @analysis
  rescue ResumeTextExtractorService::ExtractionError,
         ResumeAnalyzerService::AnalysisError => e
    @analysis.update!(status: :failed, error_message: e.message)
    raise ProcessingError, e.message
  end
end
