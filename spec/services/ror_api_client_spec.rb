# frozen_string_literal: true

require 'rails_helper'

RSpec.describe RorApiClient do
  let(:client) { described_class.new }
  let!(:valid_id) { '00tjv0s33' }
  let!(:invalid_id) { '9jg2j932g98jga9ij19jg39j3dsakjgj92g' }
  let!(:valid_name) { 'Penn State University' }
  let!(:invalid_name) { 'Giasfelfebrehbergiasfelfebrehber' }
  let!(:failed_response) do
    instance_double(
      Faraday::Response,
      success?: false,
      status: 500,
      body: '{ "errors": "Whoa nelly" }'
    )
  end

  describe '#find_by_id' do
    context 'when the response is successful', :vcr do
      it 'returns a RorApiSearchResult created from the response' do
        result = client.find_by_id(valid_id)
        expect(result.is_a?(RorApiSearchResult)).to be(true)
        expect(result.ror_id).to eq(valid_id)
        expect(result.name).to eq('Keimyung University')
      end

      context 'when no results are found' do
        it 'returns nil' do
          result = client.find_by_id(invalid_id)
          expect(result).to be_nil
        end
      end
    end

    context 'when the response is not successful' do
      before do
        allow(Faraday).to receive(:get).and_return(failed_response)
      end

      it 'throws an error' do
        expect { client.find_by_id(valid_id) }
          .to raise_error RorApiClient::RorApiError, 'Whoa nelly'
      end

      context 'when the error response body is not valid JSON' do
        let(:failed_response) do
          instance_double(
            Faraday::Response,
            success?: false,
            status: 503,
            body: '<html>Service Unavailable</html>'
          )
        end

        it 'throws an error with the HTTP status' do
          expect { client.find_by_id(valid_id) }
            .to raise_error RorApiClient::RorApiError, 'ROR API returned status 503'
        end
      end
    end

    context 'when a successful response body is not valid JSON' do
      let(:invalid_json_response) do
        instance_double(
          Faraday::Response,
          success?: true,
          status: 200,
          body: 'not json'
        )
      end

      before do
        allow(Faraday).to receive(:get).and_return(invalid_json_response)
      end

      it 'throws a RorApiError' do
        expect { client.find_by_id(valid_id) }
          .to raise_error RorApiClient::RorApiError
      end
    end

    context 'when there is a connection issue' do
      before do
        allow(Faraday).to receive(:get).and_raise Faraday::ConnectionFailed, 'Error Message'
      end

      it 'throws an error' do
        expect { client.find_by_id(valid_id) }
          .to raise_error RorApiClient::RorApiError, 'Error Message'
      end
    end
  end

  describe '#search_by_name' do
    context 'when the response is successful', :vcr do
      it 'returns a list of RorApiSearchResults created from the response' do
        results = client.search_by_name(valid_name)
        expect(results.count).to eq(20)
        expect(results.first.is_a?(RorApiSearchResult)).to be(true)
        expect(results.first.ror_id).to eq('04p491231')
        expect(results.first.name).to eq('Pennsylvania State University')
      end

      context 'when no results are found' do
        it 'returns an empty array' do
          results = client.search_by_name(invalid_name)
          expect(results).to be_empty
        end
      end
    end

    context 'when the response is not successful' do
      before do
        allow(Faraday).to receive(:get).and_return(failed_response)
      end

      it 'throws an error' do
        expect { client.search_by_name(valid_name) }
          .to raise_error RorApiClient::RorApiError, 'Whoa nelly'
      end

      context 'when the error response body is not valid JSON' do
        let(:failed_response) do
          instance_double(
            Faraday::Response,
            success?: false,
            status: 502,
            body: 'Bad Gateway'
          )
        end

        it 'throws an error with the HTTP status' do
          expect { client.search_by_name(valid_name) }
            .to raise_error RorApiClient::RorApiError, 'ROR API returned status 502'
        end
      end
    end

    context 'when a successful response body is not valid JSON' do
      let(:invalid_json_response) do
        instance_double(
          Faraday::Response,
          success?: true,
          status: 200,
          body: 'not json'
        )
      end

      before do
        allow(Faraday).to receive(:get).and_return(invalid_json_response)
      end

      it 'throws a RorApiError' do
        expect { client.search_by_name(valid_name) }
          .to raise_error RorApiClient::RorApiError
      end
    end

    context 'when the query contains special URL characters' do
      let(:ok_response) do
        instance_double(
          Faraday::Response,
          success?: true,
          status: 200,
          body: '{ "items": [] }'
        )
      end

      before do
        allow(Faraday).to receive(:get).and_return(ok_response)
      end

      it 'URL-encodes the query parameter' do
        client.search_by_name('AT&T Labs')
        expect(Faraday).to have_received(:get)
          .with('https://api.ror.org/v2/organizations?query=AT%26T%20Labs')
      end
    end

    context 'when there is a connection issue' do
      before do
        allow(Faraday).to receive(:get).and_raise Faraday::ConnectionFailed, 'Error Message'
      end

      it 'throws an error' do
        expect { client.search_by_name(valid_name) }
          .to raise_error RorApiClient::RorApiError, 'Error Message'
      end
    end
  end
end
