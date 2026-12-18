# frozen_string_literal: true

require 'rails_helper'

RSpec.describe FundingReference do
  describe 'table' do
    it { is_expected.to have_db_column(:work_version_id).with_options(null: false) }
    it { is_expected.to have_db_column(:research_organization_id).with_options(null: false) }
    it { is_expected.to have_db_column(:created_at).of_type(:datetime) }
    it { is_expected.to have_db_column(:updated_at).of_type(:datetime) }

    it { is_expected.to have_db_index(:work_version_id) }
    it { is_expected.to have_db_index(:research_organization_id) }
    it { is_expected.to have_db_index([:work_version_id, :research_organization_id]).unique(true) }
  end

  describe 'factory' do
    it { is_expected.to have_valid_factory(:funding_reference) }
  end

  describe 'associations' do
    it { is_expected.to belong_to(:work_version) }
    it { is_expected.to belong_to(:research_organization) }
  end

  describe 'validations' do
    subject { create(:funding_reference) }

    it { is_expected.to validate_uniqueness_of(:research_organization_id).scoped_to(:work_version_id) }
  end

  describe 'many-to-many relationship' do
    let(:work_versions) { create_list(:work_version, 2) }
    let(:research_organizations) { create_list(:research_organization, 2) }

    before do
      work_versions.each do |work_version|
        work_version.research_organizations << research_organizations
      end
    end

    it 'links each work version to multiple organizations' do
      expect(work_versions.first.reload.research_organizations).to match_array(research_organizations)
    end

    it 'links each organization to multiple work versions' do
      expect(research_organizations.first.reload.work_versions).to match_array(work_versions)
    end
  end
end
