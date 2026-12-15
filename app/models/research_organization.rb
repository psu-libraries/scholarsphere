# frozen_string_literal: true

class ResearchOrganization < ApplicationRecord
  validates :ror_id,
            presence: true,
            uniqueness: { case_sensitive: false }

  validates :name,
            presence: true
end
