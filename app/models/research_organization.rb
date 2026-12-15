# frozen_string_literal: true

# Local representation of a Research Organization Registry (ROR) record
# (https://ror.org/). Mirrors a subset of ROR metadata for reuse across
# creator affiliations (AuthorshipAffiliation) and future funding references,
# following DataCite's data model.
#
# - `ror_id`: The 9-character ROR identifier without the URL prefix (e.g.
#   "04p491231" rather than "https://ror.org/04p491231").
# - `name`: The organization's display name from ROR (e.g.
#   "Pennsylvania State University").
class ResearchOrganization < ApplicationRecord
  PENN_STATE_ROR_ID = '04p491231'
  PENN_STATE_NAME = 'Pennsylvania State University'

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
