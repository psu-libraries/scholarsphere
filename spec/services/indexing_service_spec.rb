# frozen_string_literal: true

require 'rails_helper'

RSpec.describe IndexingService, type: :service do
  def index_count
    Blacklight.default_index.connection.get('select', params: { q: '*:*' })['response']['numFound']
  end

  describe '.add_document' do
    context 'without calling commit' do
      it 'indexes a document into Solr and does NOT commit' do
        expect {
          described_class.add_document({ id: SecureRandom.uuid })
        }.not_to(change { index_count })
      end
    end

    context 'when calling commit' do
      it 'indexes the document into Solr' do
        expect {
          described_class.add_document({ id: SecureRandom.uuid }, commit: true)
        }.to change { index_count }.by(1)
      end
    end
  end

  describe '.add_documents' do
    let(:documents) { [{ id: SecureRandom.uuid }, { id: SecureRandom.uuid }] }

    context 'without calling commit' do
      it 'indexes the documents into Solr and does NOT commit' do
        expect {
          described_class.add_documents(documents)
        }.not_to(change { index_count })
      end
    end

    context 'when calling commit' do
      it 'indexes all documents into Solr in a single batch' do
        expect {
          described_class.add_documents(documents, commit: true)
        }.to change { index_count }.by(2)
      end
    end

    context 'when documents is empty' do
      it 'does not call Solr' do
        allow(Blacklight.default_index.connection).to receive(:add)
        described_class.add_documents([], commit: true)
        expect(Blacklight.default_index.connection).not_to have_received(:add)
      end
    end
  end

  describe '.delete_document' do
    let(:id) { SecureRandom.uuid }

    before { described_class.add_document({ id: id }, commit: true) }

    context 'without calling commit' do
      it 'removes the document from the index and does NOT commit' do
        expect {
          described_class.delete_document({ id: id })
        }.not_to(change { index_count })
      end
    end

    context 'when calling commit' do
      it 'removes the document from Solr' do
        expect {
          described_class.delete_document({ id: id }, commit: true)
        }.to change { index_count }.by(-1)
      end
    end
  end

  describe '.commit' do
    it 'calls Blacklight.default_index.connection' do
      allow(Blacklight.default_index.connection).to receive(:commit)
      described_class.commit
      expect(Blacklight.default_index.connection).to have_received(:commit)
    end
  end
end
