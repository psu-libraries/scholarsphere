# frozen_string_literal: true

class ResearchOrganization < ApplicationRecord
  has_many :authorship_affiliations,
           dependent: :destroy

  has_many :authorships,
           through: :authorship_affiliations

  validates :ror_id,
            presence: true,
            uniqueness: { case_sensitive: false }

  validates :name,
            presence: true
end
