require "rails_helper"

RSpec.describe ResumeAnalyzerService do
  let(:resume_text) { "Ruby on Rails developer with PostgreSQL experience." }
  let(:job_description) { "Looking for a Rails developer with PostgreSQL skills." }

  describe ".call" do
    let(:ai_response) do
      {
        "match_score" => 82,
        "matching_skills" => ["Ruby", "Rails"],
        "missing_skills" => ["Kubernetes"],
        "strengths" => ["Strong backend skills"],
        "improvements" => ["Add cloud experience"],
        "resume_summary" => "Experienced Rails developer.",
        "interview_questions" => ["Question 1", "Question 2", "Question 3", "Question 4", "Question 5", "Question 6"]
      }
    end

    before do
      stub_request(:post, "http://localhost:11434/api/generate")
        .to_return do
          {
            status: 200,
            body: { response: ai_response.to_json }.to_json,
            headers: { "Content-Type" => "application/json" }
          }
        end
    end

    it "returns normalized analysis results" do
      result = described_class.call(resume_text: resume_text, job_description: job_description)

      expect(result[:match_score]).to eq(82)
      expect(result[:matching_skills]).to eq(["Ruby", "Rails"])
      expect(result[:missing_skills]).to eq(["Kubernetes"])
      expect(result[:strengths]).to include("Strong backend skills")
      expect(result[:improvements]).to include("Add cloud experience")
      expect(result[:interview_questions].size).to eq(5)
      expect(result[:ai_response]["resume_summary"]).to eq("Experienced Rails developer.")
    end

    it "raises when Ollama is unreachable" do
      stub_request(:post, "http://localhost:11434/api/generate").to_raise(Errno::ECONNREFUSED)

      expect {
        described_class.call(resume_text: resume_text, job_description: job_description)
      }.to raise_error(ResumeAnalyzerService::AnalysisError, /Could not connect to Ollama/)
    end

    it "raises when AI returns invalid JSON" do
      stub_request(:post, "http://localhost:11434/api/generate")
        .to_return(status: 200, body: { response: "not json" }.to_json)

      expect {
        described_class.call(resume_text: resume_text, job_description: job_description)
      }.to raise_error(ResumeAnalyzerService::AnalysisError, /invalid JSON/)
    end

    it "estimates match score when the model returns 0 but skills match" do
      ai_response["match_score"] = 0
      ai_response["missing_skills"] = []

      result = described_class.call(resume_text: resume_text, job_description: job_description)

      expect(result[:match_score]).to eq(100)
    end

    it "parses percentage string scores" do
      ai_response["match_score"] = "78%"

      result = described_class.call(resume_text: resume_text, job_description: job_description)

      expect(result[:match_score]).to eq(78)
    end
  end
end
