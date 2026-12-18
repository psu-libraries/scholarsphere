# frozen_string_literal: true

namespace :affiliations do
  desc 'Retroactively link Penn State creators on dataset works to the Penn State ResearchOrganization'
  task backfill_datasets: :environment do
    created_count = BackfillDatasetAffiliations.call
    puts "Created #{created_count} Penn State authorship affiliation(s) for dataset works."
  end
end
