require "rails_helper"

RSpec.describe AnalysisProcessorService do
  describe ".call" do
    let(:analysis) { create(:analysis, :with_resume) }
    let(:ai_result) do
      {
        match_score: 90,
        matching_skills: ["Ruby"],
        missing_skills: ["Go"],
        strengths: "Great communicator",
        improvements: "Learn Go",
        interview_questions: ["Q1", "Q2", "Q3", "Q4", "Q5"],
        ai_response: { "resume_summary" => "Summary" }
      }
    end

    before do
      allow(ResumeTextExtractorService).to receive(:call).and_return("Extracted resume text")
      allow(ResumeAnalyzerService).to receive(:call).and_return(ai_result)
    end

    it "extracts text, analyzes, and updates the analysis" do
      result = described_class.call(analysis)

      expect(ResumeTextExtractorService).to have_received(:call).with(analysis.resume)
      expect(ResumeAnalyzerService).to have_received(:call).with(
        resume_text: "Extracted resume text",
        job_description: analysis.job_description
      )
      expect(result.match_score).to eq(90)
      expect(result.resume_text).to eq("Extracted resume text")
      expect(result.status).to eq("completed")
    end

    it "marks the analysis as failed when extraction fails" do
      allow(ResumeTextExtractorService).to receive(:call)
        .and_raise(ResumeTextExtractorService::ExtractionError, "bad file")

      expect {
        described_class.call(analysis)
      }.to raise_error(AnalysisProcessorService::ProcessingError, "bad file")

      expect(analysis.reload.status).to eq("failed")
      expect(analysis.error_message).to eq("bad file")
    end
  end
end
