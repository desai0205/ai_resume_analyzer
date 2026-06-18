require "rails_helper"

RSpec.describe AnalysisJob, type: :job do
  include ActiveJob::TestHelper

  let(:analysis) { create(:analysis, :with_resume, status: :pending) }

  it "processes the analysis in the background" do
    allow(AnalysisProcessorService).to receive(:call) do |record|
      record.update!(status: :completed, match_score: 90)
      record
    end

    perform_enqueued_jobs do
      described_class.perform_later(analysis.id)
    end

    expect(AnalysisProcessorService).to have_received(:call).with(analysis)
    expect(analysis.reload.status).to eq("completed")
  end
end
