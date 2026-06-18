FactoryBot.define do
  factory :analysis do
    job_description do
      "We are looking for a Senior Ruby on Rails developer with PostgreSQL experience."
    end
    resume_text { "Experienced Ruby on Rails developer with 5 years of experience." }
    match_score { 85 }
    status { "completed" }
    matching_skills { %w[Ruby Rails PostgreSQL] }
    missing_skills { %w[Kubernetes Docker] }
    strengths { "Strong backend experience\nExcellent problem solving" }
    improvements { "Add more DevOps experience\nHighlight leadership skills" }
    interview_questions do
      [
        "Describe your experience with Rails.",
        "How do you optimize database queries?",
        "Tell me about a challenging project.",
        "How do you approach testing?",
        "Why are you interested in this role?"
      ]
    end
    ai_response do
      {
        "match_score" => 85,
        "matching_skills" => %w[Ruby Rails PostgreSQL],
        "missing_skills" => %w[Kubernetes Docker],
        "strengths" => ["Strong backend experience", "Excellent problem solving"],
        "improvements" => ["Add more DevOps experience", "Highlight leadership skills"],
        "resume_summary" => "A skilled Rails developer with strong backend expertise.",
        "interview_questions" => interview_questions
      }
    end

    trait :with_resume do
      after(:build) do |analysis|
        analysis.resume.attach(
          io: File.open(Rails.root.join("spec/fixtures/files/sample.pdf")),
          filename: "sample.pdf",
          content_type: "application/pdf"
        )
      end
    end
  end
end
