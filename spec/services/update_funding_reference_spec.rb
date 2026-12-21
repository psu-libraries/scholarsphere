# frozen_string_literal: true

require 'rails_helper'

RSpec.describe UpdateFundingReference do
  let(:work_version) { create(:work_version) }
  let(:ror_client) { instance_double(RorApiClient) }

  describe '.call' do
    context 'when the research organizations already exist locally' do
      let!(:organization) do
        create(:research_organization, ror_id: '015w2mp89', name: 'Existing Funder Organization')
      end
      let!(:second_organization) do
        create(:research_organization, ror_id: '021nxhr62', name: 'National Science Foundation')
      end

      before do
        allow(ror_client).to receive(:find_by_id)
      end

      it 'links multiple funders to the work version without calling the ROR API' do
        expect {
          described_class.call(
            work_version:,
            funders: [
              { ror_id: '015w2mp89', name: 'Existing Funder Organization' },
              { ror_id: '021nxhr62', name: 'National Science Foundation' }
            ],
            ror_client:
          )
        }.to change(FundingReference, :count).by(2)

        expect(work_version.reload.research_organizations)
          .to contain_exactly(organization, second_organization)
        expect(ror_client).not_to have_received(:find_by_id)
      end

      it 'deduplicates funders with the same ROR ID' do
        expect {
          described_class.call(
            work_version:,
            funders: [
              { ror_id: '015w2mp89', name: 'Existing Funder Organization' },
              { ror_id: '015W2MP89', name: 'Existing Funder Organization' }
            ],
            ror_client:
          )
        }.to change(FundingReference, :count).by(1)

        expect(work_version.reload.research_organizations).to contain_exactly(organization)
      end

      context 'when the work version already had a different funder' do
        let!(:old_organization) { create(:research_organization) }

        before do
          create(:funding_reference, work_version:, research_organization: old_organization)
        end

        it 'removes funders no longer in the list and adds new ones' do
          described_class.call(
            work_version:,
            funders: [{ ror_id: '015w2mp89', name: 'Existing Funder Organization' }],
            ror_client:
          )

          expect(work_version.reload.research_organizations).to contain_exactly(organization)
        end
      end
    end

    context 'when a research organization does not exist locally' do
      let(:ror_result) do
        instance_double(RorApiSearchResult, ror_id: '021nxhr62', name: 'National Science Foundation')
      end

      before do
        allow(ror_client).to receive(:find_by_id).with('021nxhr62').and_return(ror_result)
      end

      it 'fetches the organization from ROR, creates it, and links it to the work version' do
        expect {
          described_class.call(
            work_version:,
            funders: [{ ror_id: '021nxhr62', name: 'NSF' }],
            ror_client:
          )
        }.to change(ResearchOrganization, :count).by(1)
          .and change(FundingReference, :count).by(1)

        created_org = ResearchOrganization.find_by(ror_id: '021nxhr62')
        expect(created_org.name).to eq('National Science Foundation')
        expect(work_version.reload.research_organizations).to contain_exactly(created_org)
      end
    end

    context 'when the ROR ID is not found in ROR' do
      before do
        allow(ror_client).to receive(:find_by_id).with('invalid12').and_return(nil)
        allow(Rails.logger).to receive(:warn)
      end

      it 'does not create a research organization or funding reference' do
        expect {
          described_class.call(
            work_version:,
            funders: [{ ror_id: 'invalid12', name: 'Unknown' }],
            ror_client:
          )
        }.not_to change(FundingReference, :count)

        expect(ResearchOrganization.find_by(ror_id: 'invalid12')).to be_nil
        expect(Rails.logger).to have_received(:warn).with(/invalid12/)
      end
    end

    context 'when the ROR API raises an error' do
      before do
        allow(ror_client).to receive(:find_by_id).and_raise(RorApiClient::RorApiError, 'Timeout')
        allow(Rails.logger).to receive(:error)
      end

      context 'when a fallback name is provided' do
        it 'creates the organization using the fallback name and links it' do
          expect {
            described_class.call(
              work_version:,
              funders: [{ ror_id: '021nxhr62', name: 'National Science Foundation' }],
              ror_client:
            )
          }.to change(ResearchOrganization, :count).by(1)
            .and change(FundingReference, :count).by(1)

          created_org = ResearchOrganization.find_by(ror_id: '021nxhr62')
          expect(created_org.name).to eq('National Science Foundation')
          expect(work_version.reload.research_organizations).to contain_exactly(created_org)
          expect(Rails.logger).to have_received(:error).with(/Timeout/)
        end
      end

      context 'when no fallback name is provided' do
        it 'does not raise and does not create a funding reference' do
          expect {
            described_class.call(
              work_version:,
              funders: [{ ror_id: '021nxhr62', name: '' }],
              ror_client:
            )
          }.not_to change(FundingReference, :count)

          expect(Rails.logger).to have_received(:error).with(/Timeout/)
        end
      end
    end

    context 'when funders is empty' do
      let!(:organization) { create(:research_organization) }

      before do
        create(:funding_reference, work_version:, research_organization: organization)
      end

      it 'removes existing funding references' do
        expect {
          described_class.call(work_version:, funders: [], ror_client:)
        }.to change(FundingReference, :count).by(-1)

        expect(work_version.reload.funding_references).to be_empty
      end
    end
  end
end
