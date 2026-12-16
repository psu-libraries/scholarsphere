# frozen_string_literal: true

class CreateResearchOrganizations < ActiveRecord::Migration[8.1]
  def change
    create_table :research_organizations do |t|
      t.string :ror_id, null: false
      t.string :name, null: false

      t.timestamps
    end

    add_index :research_organizations, :ror_id, unique: true
  end
end
