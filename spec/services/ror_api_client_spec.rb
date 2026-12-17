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

  describe '#search_by_id' do
    context 'when the response is successful', :vcr do
      it 'returns a RorApiSearchResult created from the response' do
        result = client.search_by_id(valid_id)
        expect(result.is_a?(RorApiSearchResult)).to be(true)
        expect(result.ror_id).to eq(valid_id)
        expect(result.name).to eq('Keimyung University')
      end

      context 'when no results are found' do
        it 'returns nil' do
          result = client.search_by_id(invalid_id)
          expect(result).to be_nil
        end
      end
    end

    context 'when the response is not successful' do
      before do
        allow(Faraday).to receive(:get).and_return(failed_response)
      end

      it 'throws an error' do
        expect { client.search_by_id(valid_id) }
          .to raise_error RorApiClient::RorApiError, 'Whoa nelly'
      end
    end

    context 'when there is a connection issue' do
      before do
        allow(Faraday).to receive(:get).and_raise Faraday::ConnectionFailed, 'Error Message'
      end

      it 'throws an error' do
        expect { client.search_by_id(valid_id) }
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
