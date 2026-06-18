require "rails_helper"

RSpec.describe Analysis, type: :model do
  describe "validations" do
    it "requires a job description" do
      analysis = build(:analysis, job_description: nil)
      expect(analysis).not_to be_valid
      expect(analysis.errors[:job_description]).to include("can't be blank")
    end

    it "requires a resume on create" do
      analysis = build(:analysis, :with_resume)
      analysis.resume.purge
      expect(analysis).not_to be_valid
      expect(analysis.errors[:resume]).to include("can't be blank")
    end

    it "rejects unsupported file types" do
      analysis = build(:analysis)
      analysis.resume.attach(
        io: StringIO.new("not a resume"),
        filename: "notes.txt",
        content_type: "text/plain"
      )
      expect(analysis).not_to be_valid
      expect(analysis.errors[:resume]).to include("must be a PDF or DOCX file")
    end

    it "is valid with a PDF resume and job description" do
      analysis = build(:analysis, :with_resume)
      expect(analysis).to be_valid
    end
  end

  describe "#resume_summary" do
    it "returns the summary from ai_response" do
      analysis = build(:analysis)
      expect(analysis.resume_summary).to eq("A skilled Rails developer with strong backend expertise.")
    end
  end

  describe "#match_score_percentage" do
    it "clamps the score between 0 and 100" do
      expect(build(:analysis, match_score: 150).match_score_percentage).to eq(100)
      expect(build(:analysis, match_score: -10).match_score_percentage).to eq(0)
    end
  end

  describe "#strengths_list" do
    it "parses newline-separated strengths" do
      analysis = build(:analysis, strengths: "First strength\nSecond strength")
      expect(analysis.strengths_list).to eq(["First strength", "Second strength"])
    end
  end
end
