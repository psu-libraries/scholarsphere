# frozen_string_literal: true

class FundingReference < ApplicationRecord
  belongs_to :work_version
  belongs_to :research_organization

  validates :research_organization_id,
            uniqueness: { scope: :work_version_id }
end
