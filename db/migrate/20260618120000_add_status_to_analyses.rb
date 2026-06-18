class AddStatusToAnalyses < ActiveRecord::Migration[8.1]
  def change
    add_column :analyses, :status, :string, default: "pending", null: false
    add_column :analyses, :error_message, :text
    add_index :analyses, :status
  end
end
