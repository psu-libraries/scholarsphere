class AddContainsHumanSubjectsToWork < ActiveRecord::Migration[8.1]
  def change
    add_column :works, :contains_human_subjects, :boolean
  end
end
