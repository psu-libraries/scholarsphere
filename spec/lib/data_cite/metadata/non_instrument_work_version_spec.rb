# frozen_string_literal: true

require 'rails_helper'
require 'data_cite'

RSpec.describe DataCite::Metadata::NonInstrumentWorkVersion do
  subject(:metadata) { described_class.new(resource: work_version, public_identifier: uuid) }

  let(:uuid) { 'abc-123' }

  let(:attributes) { metadata.attributes }

  let(:work_version) { build_stubbed(:work_version, :with_complete_metadata, creators: [creator]) }
  let(:work) { work_version.work }

  let(:creator) { build_stubbed(:authorship, :with_orcid) }

  before do
    metadata.public_url_source = ->(id) { "http://example.test/resources/#{id}" }
  end

  describe '::RESOURCE_TYPES' do
    it 'maps each of our Work::Types to a corresponding one in DataCite' do
      expect(described_class::RESOURCE_TYPES.keys).to match_array(Work::Types.all - ['instrument'])
    end
  end

  describe '#initialize' do
    it 'accepts a WorkVersion and public identifier (uuid)' do
      metadata = described_class.new(resource: work_version, public_identifier: uuid)
      expect(metadata.resource).to eq work_version
      expect(metadata.public_identifier).to eq uuid
    end
  end

  describe '#attributes' do
    context 'when given the happy path' do
      it "maps the given WorkVersion's attributes into ones needed by DataCite" do
        expect(attributes[:titles]).to eq([{ title: work_version.title }])
        description = attributes[:descriptions].first
        expect(description[:descriptionType]).to eq 'Abstract'
        expect(description[:description]).to eq work_version.description

        # The following are tested thoroughly below
        expect(attributes[:url]).to be_present
        expect(attributes[:creators]).to be_present
        expect(attributes[:publicationYear]).to be_present
        expect(attributes.dig(:types, :resourceTypeGeneral)).to be_present
      end

      describe 'url generation' do
        before do
          metadata.public_url_source = nil # Clear a previously injected mock
        end

        it 'uses the real public URL for a resource' do
          expected_url = Rails.application.routes.url_helpers.resource_url(uuid)
          expect(attributes[:url]).to eq expected_url
        end
      end
    end

    context 'when given variants of the publication year' do
      subject(:publication_year) { attributes[:publicationYear] }

      context 'when the publication_date can be parsed' do
        before { work_version.published_date = '2019-12-16' }

        it 'parses the publication_date and uses the year' do
          expect(publication_year).to eq 2019
        end
      end

      context 'when the publication_date is EDTF' do
        before { work_version.published_date = '2019-06?' }

        it 'parses the publication_date and uses the year' do
          expect(publication_year).to eq 2019
        end
      end

      context 'when the publication_date cannot be parsed' do
        before do
          work_version.published_date = 'nonsense'
          work_version.created_at = Time.zone.parse('2019-12-16')
        end

        it 'uses the year from the date the record was created' do
          expect(publication_year).to eq 2019
        end
      end
    end

    context 'when given variants of the work_type' do
      context 'with the default work type' do
        it 'maps to the correct resource type' do
          expect(attributes.dig(:types, :resourceTypeGeneral)).to eq 'Dataset'
        end
      end
    end

    context 'when the creators may or may not have ORCiDs' do
      subject(:first_creator) { attributes[:creators].first }

      context 'when the creator has no orcid' do
        before { creator.actor = nil }

        it "sets the creator's name" do
          expect(first_creator).to eq(
            name: work_version.creators.first.display_name
          )
        end
      end

      context 'when the creator has an ORCiD' do
        before { creator.actor.orcid = '1111-2222-3333-4444' }

        it "sets the creator's name and provides the ORCiD" do
          expect(first_creator).to eq(
            name: work_version.creators.first.display_name,
            nameIdentifiers: [
              {
                nameIdentifier: '1111-2222-3333-4444',
                nameIdentifierScheme: 'ORCID',
                schemeUri: 'http://orcid.org/'
              }
            ]
          )
        end
      end
    end

    context 'when the creators may or may not have research organization affiliations' do
      subject(:first_creator) { attributes[:creators].first }

      context 'when the creator has no affiliations' do
        before { creator.actor = nil }

        it 'does not include affiliation in the creator attributes' do
          expect(first_creator).not_to have_key(:affiliation)
        end
      end

      context 'when the creator has a research organization affiliation' do
        let(:research_org) do
          build_stubbed(:research_organization,
                        ror_id: ResearchOrganization::PENN_STATE_ROR_ID,
                        name: ResearchOrganization::PENN_STATE_NAME)
        end

        before do
          creator.actor = nil
          allow(creator).to receive(:research_organizations).and_return([research_org])
        end

        it 'includes the ROR affiliation metadata' do
          expect(first_creator).to eq(
            name: work_version.creators.first.display_name,
            affiliation: [
              {
                name: 'Pennsylvania State University',
                affiliationIdentifier: 'https://ror.org/04p491231',
                affiliationIdentifierScheme: 'ROR',
                schemeUri: 'https://ror.org/'
              }
            ]
          )
        end
      end
    end
  end

  describe '#validate!' do
    context 'when title is blank' do
      before { work_version.title = nil }

      it { expect { metadata.validate! }.to raise_error(DataCite::Metadata::ValidationError) }
    end

    context 'when publication_date and created_at are empty/blank' do
      before do
        work_version.published_date = nil
        work_version.created_at = nil
      end

      it { expect { metadata.validate! }.to raise_error(DataCite::Metadata::ValidationError) }
    end

    context 'when work_type is empty' do
      before { work.work_type = nil }

      it { expect { metadata.validate! }.to raise_error(DataCite::Metadata::ValidationError) }
    end

    context 'when description is empty' do
      before { work_version.description = nil }

      it { expect { metadata.validate! }.to raise_error(DataCite::Metadata::ValidationError) }
    end
  end
end
