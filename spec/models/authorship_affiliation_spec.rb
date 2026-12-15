# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AuthorshipAffiliation do
  describe 'table' do
    it { is_expected.to have_db_column(:authorship_id).with_options(null: false) }
    it { is_expected.to have_db_column(:research_organization_id).with_options(null: false) }
    it { is_expected.to have_db_column(:created_at).of_type(:datetime) }
    it { is_expected.to have_db_column(:updated_at).of_type(:datetime) }

    it { is_expected.to have_db_index(:authorship_id) }
    it { is_expected.to have_db_index(:research_organization_id) }
    it { is_expected.to have_db_index([:authorship_id, :research_organization_id]).unique(true) }
  end

  describe 'factory' do
    it { is_expected.to have_valid_factory(:authorship_affiliation) }
  end

  describe 'associations' do
    it { is_expected.to belong_to(:authorship) }
    it { is_expected.to belong_to(:research_organization) }
  end

  describe 'validations' do
    subject { create(:authorship_affiliation) }

    it { is_expected.to validate_uniqueness_of(:research_organization_id).scoped_to(:authorship_id) }
  end
end
