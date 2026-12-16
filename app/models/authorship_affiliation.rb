# frozen_string_literal: true

class AuthorshipAffiliation < ApplicationRecord
  belongs_to :authorship
  belongs_to :research_organization

  validates :research_organization_id,
            uniqueness: { scope: :authorship_id }
end
