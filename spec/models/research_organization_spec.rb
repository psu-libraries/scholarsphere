# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ResearchOrganization do
  describe 'table' do
    it { is_expected.to have_db_column(:ror_id).of_type(:string).with_options(null: false) }
    it { is_expected.to have_db_column(:name).of_type(:string).with_options(null: false) }
    it { is_expected.to have_db_column(:created_at).of_type(:datetime) }
    it { is_expected.to have_db_column(:updated_at).of_type(:datetime) }

    it { is_expected.to have_db_index(:ror_id).unique(true) }
  end

  describe 'factory' do
    it { is_expected.to have_valid_factory(:research_organization) }
  end

  describe 'associations' do
    it { is_expected.to have_many(:authorship_affiliations).dependent(:destroy) }
    it { is_expected.to have_many(:authorships).through(:authorship_affiliations) }
    it { is_expected.to have_many(:funding_references).dependent(:destroy) }
    it { is_expected.to have_many(:work_versions).through(:funding_references) }
  end

  describe 'validations' do
    subject { build(:research_organization) }

    it { is_expected.to validate_presence_of(:ror_id) }
    it { is_expected.to validate_uniqueness_of(:ror_id).case_insensitive }
    it { is_expected.to validate_presence_of(:name) }
  end

  describe '::PENN_STATE_ROR_ID' do
    subject { described_class::PENN_STATE_ROR_ID }

    it { is_expected.to eq('04p491231') }
  end

  describe '::PENN_STATE_NAME' do
    subject { described_class::PENN_STATE_NAME }

    it { is_expected.to eq('Pennsylvania State University') }
  end
end
