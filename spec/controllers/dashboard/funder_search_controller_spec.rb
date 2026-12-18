# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Dashboard::FunderSearchController do
  let(:user) { create(:user) }
  let(:mock_client) { instance_double(RorApiClient) }

  before do
    allow(RorApiClient).to receive(:new).and_return(mock_client)
  end

  describe 'GET #index' do
    let(:query) { 'Penn State' }
    let(:perform_request) { get :index, params: { q: query } }

    context 'when signed in' do
      before { log_in user }

      context 'when the query has at least 3 characters' do
        let(:results) do
          [
            instance_double(RorApiSearchResult, ror_id: '04p491231', name: 'Pennsylvania State University'),
            instance_double(RorApiSearchResult, ror_id: '021nxhr62', name: 'National Science Foundation')
          ]
        end

        before do
          allow(mock_client).to receive(:search_by_name).with('Penn State').and_return(results)
          perform_request
        end

        it 'returns matching funders as json' do
          expect(response).to be_successful
          expect(response.parsed_body).to contain_exactly(
            { 'ror_id' => '04p491231', 'name' => 'Pennsylvania State University' },
            { 'ror_id' => '021nxhr62', 'name' => 'National Science Foundation' }
          )
        end
      end

      context 'when the query has fewer than 3 characters' do
        let(:query) { 'Pe' }

        before do
          allow(mock_client).to receive(:search_by_name)
          perform_request
        end

        it 'returns an empty array without querying ROR' do
          expect(response).to be_successful
          expect(response.parsed_body).to eq([])
          expect(mock_client).not_to have_received(:search_by_name)
        end
      end

      context 'when the ROR API raises an error' do
        before do
          allow(mock_client).to receive(:search_by_name).and_raise(RorApiClient::RorApiError, 'Service down')
          allow(Rails.logger).to receive(:error)
          perform_request
        end

        it 'returns a 503 service unavailable response with an error message' do
          expect(response).to have_http_status(:service_unavailable)
          expect(response.parsed_body).to eq(
            'error' => I18n.t('dashboard.form.details.funder_search.error')
          )
          expect(Rails.logger).to have_received(:error).with(/Service down/)
        end
      end
    end

    context 'when not signed in' do
      before { perform_request }

      it 'redirects to root' do
        expect(response).to redirect_to(root_path)
      end
    end
  end
end
