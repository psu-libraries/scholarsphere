# frozen_string_literal: true

class BackfillDatasetAffiliations
  def self.call
    new.call
  end

  def call
    penn_state = ResearchOrganization.penn_state
    created_count = 0

    dataset_psu_authorships.find_each do |authorship|
      affiliation = AuthorshipAffiliation.find_or_initialize_by(
        authorship: authorship,
        research_organization: penn_state
      )
      next unless affiliation.new_record?

      affiliation.save!
      created_count += 1
    end

    created_count
  end

  private

    def dataset_psu_authorships
      Authorship
        .joins(:actor)
        .joins('INNER JOIN work_versions ON work_versions.id = authorships.resource_id')
        .joins('INNER JOIN works ON works.id = work_versions.work_id')
        .where(resource_type: 'WorkVersion')
        .where(works: { work_type: 'dataset' })
        .where.not(actors: { psu_id: [nil, ''] })
    end
end
