# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Authorship do
  describe 'table' do
    it { is_expected.to have_db_column(:resource_id) }
    it { is_expected.to have_db_column(:resource_type) }
    it { is_expected.to have_db_column(:actor_id) }
    it { is_expected.to have_db_column(:display_name).of_type(:string) }
    it { is_expected.to have_db_column(:given_name).of_type(:string) }
    it { is_expected.to have_db_column(:surname).of_type(:string) }
    it { is_expected.to have_db_column(:email).of_type(:string) }
    it { is_expected.to have_db_column(:position).of_type(:integer) }
    it { is_expected.to have_db_column(:created_at).of_type(:datetime) }
    it { is_expected.to have_db_column(:updated_at).of_type(:datetime) }
  end

  describe 'factory' do
    it { is_expected.to have_valid_factory(:authorship) }
  end

  describe 'associations' do
    it { is_expected.to belong_to(:resource) }
    it { is_expected.to belong_to(:actor).optional }
    it { is_expected.to have_many(:authorship_affiliations).dependent(:destroy) }
    it { is_expected.to have_many(:research_organizations).through(:authorship_affiliations) }
    it { is_expected.to accept_nested_attributes_for(:authorship_affiliations).allow_destroy(true) }
  end

  describe '#default_authorship_affiliations' do
    context 'when the authorship already has affiliations' do
      let(:authorship) { create(:authorship) }
      let!(:affiliation) { create(:authorship_affiliation, authorship: authorship) }

      it 'returns the existing affiliations' do
        expect(authorship.default_authorship_affiliations).to contain_exactly(affiliation)
      end
    end

    context 'when the authorship has a psu_id and no affiliations' do
      let(:actor) { build(:actor, psu_id: 'abc123') }
      let(:authorship) { build(:authorship, actor: actor) }

      it 'builds a Penn State affiliation' do
        affiliations = authorship.default_authorship_affiliations
        expect(affiliations.size).to eq(1)
        expect(affiliations.first.research_organization).to eq(ResearchOrganization.penn_state)
      end
    end

    context 'when the authorship does not have a psu_id and no affiliations' do
      let(:authorship) { build(:authorship, actor: nil) }

      it 'returns an empty array' do
        expect(authorship.default_authorship_affiliations).to be_empty
      end
    end
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:display_name) }
    it { is_expected.to validate_presence_of(:position) }
  end

  describe 'default values' do
    context 'without a linked actor' do
      subject { described_class.new }

      its(:given_name) { is_expected.to be_nil }
      its(:surname) { is_expected.to be_nil }
      its(:email) { is_expected.to be_nil }
    end

    context 'with a linked actor' do
      subject { described_class.new(actor: actor) }

      let(:actor) { build(:actor) }

      its(:given_name) { is_expected.to eq(actor.given_name) }
      its(:surname) { is_expected.to eq(actor.surname) }
      its(:email) { is_expected.to eq(actor.email) }
    end

    context 'with existing values' do
      subject { described_class.new(given_name: 'x', surname: 'y', email: 'z', actor: actor) }

      let(:actor) { build(:actor) }

      its(:given_name) { is_expected.to eq('x') }
      its(:surname) { is_expected.to eq('y') }
      its(:email) { is_expected.to eq('z') }
    end
  end

  describe '#instance_token' do
    context 'without a token' do
      subject(:authorship) { create(:authorship) }

      its(:instance_token) { is_expected.not_to be_nil }
    end

    context 'when providing a token' do
      subject(:authorship) { create(:authorship, instance_token: token) }

      let(:token) { SecureRandom.uuid }

      its(:instance_token) { is_expected.to eq(token) }
    end
  end

  describe 'singlevalued fields' do
    it_behaves_like 'a singlevalued field', :surname
    it_behaves_like 'a singlevalued field', :given_name
    it_behaves_like 'a singlevalued field', :email
  end

  describe 'PaperTrail::Versions', :versioning do
    it { is_expected.to respond_to(:changed_by_system).and respond_to(:changed_by_system=) }
    it { is_expected.to be_versioned }

    context 'when the record is marked as changed by the system' do
      let(:authorship) { create(:authorship, changed_by_system: true) }

      it "writes a version with the flag saved in PaperTrail's metadata" do
        expect(authorship.reload.versions.length).to eq 1

        paper_trail_version = authorship.versions.first

        expect(paper_trail_version.changed_by_system).to eq(true)
      end
    end

    context 'when the record is NOT marked as changed by the system' do
      let(:authorship) { create(:authorship) }

      it "writes a version and stores the record's type and id into the version metadata" do
        paper_trail_version = authorship.versions.first

        expect(paper_trail_version.resource_id).to eq(authorship.resource_id)
        expect(paper_trail_version.resource_type).to eq(authorship.resource_type)
        expect(paper_trail_version.changed_by_system).to eq(false)
      end
    end
  end
end
