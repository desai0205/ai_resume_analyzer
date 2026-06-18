require "rails_helper"

RSpec.describe ResumeTextExtractorService do
  describe ".call" do
    it "extracts text from a PDF resume" do
      analysis = create(:analysis, :with_resume)
      page = instance_double(PDF::Reader::Page, text: "Hello World")
      reader = instance_double(PDF::Reader, pages: [page])
      allow(PDF::Reader).to receive(:new).and_return(reader)

      text = described_class.call(analysis.resume)
      expect(text).to include("Hello World")
    end

    it "raises when no file is attached" do
      analysis = create(:analysis, :with_resume)
      analysis.resume.purge

      expect {
        described_class.call(analysis.resume)
      }.to raise_error(ResumeTextExtractorService::ExtractionError, /No resume file attached/)
    end

    it "raises for unsupported file types" do
      analysis = build(:analysis)
      analysis.resume.attach(
        io: StringIO.new("plain text"),
        filename: "resume.txt",
        content_type: "text/plain"
      )

      expect {
        described_class.call(analysis.resume)
      }.to raise_error(ResumeTextExtractorService::ExtractionError, /Unsupported file type/)
    end
  end
end
