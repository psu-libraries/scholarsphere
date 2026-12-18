# frozen_string_literal: true

class CreateFundingReferences < ActiveRecord::Migration[8.1]
  def change
    create_table :funding_references do |t|
      t.references :work_version, null: false, foreign_key: true
      t.references :research_organization, null: false, foreign_key: true

      t.timestamps
    end

    add_index :funding_references,
              [:work_version_id, :research_organization_id],
              unique: true,
              name: 'index_funding_references_on_work_version_and_organization'
  end
end
