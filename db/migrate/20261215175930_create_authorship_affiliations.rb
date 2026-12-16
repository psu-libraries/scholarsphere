# frozen_string_literal: true

class CreateAuthorshipAffiliations < ActiveRecord::Migration[8.1]
  def change
    create_table :authorship_affiliations do |t|
      t.references :authorship, null: false, foreign_key: true
      t.references :research_organization, null: false, foreign_key: true

      t.timestamps
    end

    add_index :authorship_affiliations,
              [:authorship_id, :research_organization_id],
              unique: true,
              name: 'index_authorship_affiliations_on_authorship_and_organization'
  end
end
