require "rails_helper"

RSpec.describe "Analyses", type: :request do
  include ActiveJob::TestHelper

  describe "GET /analyses/new" do
    it "renders the upload form" do
      get new_analysis_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Analyze Your Resume")
      expect(response.body).to include("Job Description")
    end
  end

  describe "POST /analyses" do
    let(:job_description) { "Senior Ruby on Rails developer needed." }
    let(:resume_file) { fixture_file_upload("sample.pdf", "application/pdf") }

    it "creates an analysis and redirects to results" do
      allow(AnalysisProcessorService).to receive(:call) do |analysis|
        analysis.update!(
          status: :completed,
          resume_text: "Extracted text",
          match_score: 78,
          matching_skills: ["Ruby"],
          missing_skills: ["AWS"],
          strengths: "Solid experience",
          improvements: "Add cloud skills",
          interview_questions: ["Q1", "Q2", "Q3", "Q4", "Q5"],
          ai_response: { "resume_summary" => "A strong candidate." }
        )
        analysis
      end

      expect {
        post analyses_path, params: {
          analysis: {
            job_description: job_description,
            resume: resume_file
          }
        }
      }.to change(Analysis, :count).by(1)
        .and have_enqueued_job(AnalysisJob)

      analysis = Analysis.last
      expect(response).to redirect_to(analysis_path(analysis))

      perform_enqueued_jobs
      follow_redirect!
      expect(response.body).to include("78%")
      expect(response.body).to include("Ruby")
      expect(response.body).to include("AWS")
    end

    it "renders errors when job description is missing" do
      post analyses_path, params: {
        analysis: { job_description: "", resume: resume_file }
      }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("error")
    end

    it "shows an error when processing fails" do
      allow(ResumeTextExtractorService).to receive(:call).and_return("Extracted text")
      allow(ResumeAnalyzerService).to receive(:call)
        .and_raise(ResumeAnalyzerService::AnalysisError, "Ollama unavailable")

      post analyses_path, params: {
        analysis: {
          job_description: job_description,
          resume: resume_file
        }
      }

      analysis = Analysis.last
      perform_enqueued_jobs

      get analysis_path(analysis)
      expect(response.body).to include("Analysis Failed")
      expect(response.body).to include("Ollama unavailable")
    end
  end

  describe "GET /analyses/:id" do
    it "displays the analysis dashboard" do
      analysis = create(:analysis, :with_resume)

      get analysis_path(analysis)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Analysis Results")
      expect(response.body).to include("85%")
      expect(response.body).to include("Matching Skills")
      expect(response.body).to include("Missing Skills")
      expect(response.body).to include("Interview Questions")
    end

    it "shows processing state for pending analyses" do
      analysis = create(:analysis, :with_resume, status: :pending, match_score: nil)

      get analysis_path(analysis)

      expect(response.body).to include("Analyzing Your Resume")
    end
  end

  describe "GET /analyses/:id/status" do
    it "returns analysis status as JSON" do
      analysis = create(:analysis, :with_resume, status: :processing)

      get status_analysis_path(analysis), headers: { Accept: "application/json" }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq("status" => "processing", "error_message" => nil)
    end
  end
end
