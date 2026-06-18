class CreateAnalyses < ActiveRecord::Migration[8.1]
  def change
    create_table :analyses do |t|
      t.text :job_description, null: false
      t.text :resume_text
      t.integer :match_score
      t.jsonb :matching_skills, default: []
      t.jsonb :missing_skills, default: []
      t.text :strengths
      t.text :improvements
      t.jsonb :interview_questions, default: []
      t.jsonb :ai_response, default: {}

      t.timestamps
    end
  end
end
