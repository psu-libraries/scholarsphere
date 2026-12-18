# frozen_string_literal: true

require 'rails_helper'

RSpec.describe RorApiSearchResult do
  subject(:result) { described_class.new(raw_record) }

  let(:raw_record) do
    {
      'id' => 'https://ror.org/04p491231',
      'names' => [
        { 'value' => 'PSU', 'types' => ['acronym'] },
        { 'value' => 'Pennsylvania State University', 'types' => %w[label ror_display] }
      ]
    }
  end

  describe '#name' do
    it 'returns the value of the ror_display name' do
      expect(result.name).to eq('Pennsylvania State University')
    end

    context 'when no ror_display name is present' do
      let(:raw_record) do
        {
          'id' => 'https://ror.org/04p491231',
          'names' => [{ 'value' => 'PSU', 'types' => ['acronym'] }]
        }
      end

      it 'returns nil' do
        expect(result.name).to be_nil
      end
    end
  end

  describe '#ror_id' do
    it 'extracts the 9-character ROR identifier from the URL' do
      expect(result.ror_id).to eq('04p491231')
    end

    context 'when id is blank' do
      let(:raw_record) { { 'id' => '', 'names' => [] } }

      it 'returns nil' do
        expect(result.ror_id).to be_nil
      end
    end
  end
end
