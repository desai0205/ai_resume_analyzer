class AnalysisJob < ApplicationJob
  queue_as :default

  def perform(analysis_id)
    analysis = Analysis.find(analysis_id)
    AnalysisProcessorService.call(analysis)
  rescue AnalysisProcessorService::ProcessingError => e
    Rails.logger.error("[AnalysisJob] Analysis #{analysis_id} failed: #{e.message}")
  end
end
