# frozen_string_literal: true

require 'rails_helper'
require_relative '../_shared_examples_for_work_deposit_pathway_form'
require_relative '../_shared_examples_for_details_form'

RSpec.describe WorkDepositPathway::DataAndCode::DetailsForm, type: :model do
  subject(:form) { described_class.new(wv) }

  let(:wv) {
    build(
      :work_version,
      attributes: {
        'description' => description,
        'published_date' => '2024',
        'subtitle' => 'test subtitle',
        'keyword' => 'test keyword',
        'publisher' => 'test publisher',
        'related_url' => 'test related_url',
        'subject' => 'test subject',
        'language' => 'test language',
        'based_near' => 'test location',
        'source' => 'test source',
        'version_name' => '1.0.0'
      }
    )
  }

  let(:description) { 'test description' }

  it_behaves_like 'a work deposit pathway form'
  it_behaves_like 'a work deposit pathway details form'

  describe '.form_fields' do
    it "returns a frozen array of the names of the form's fields" do
      expect(described_class.form_fields).to match_array %w{
        description
        published_date
        subtitle
        keyword
        publisher
        related_url
        subject
        language
        based_near
        source
        version_name
      }

      expect(described_class.form_fields).to be_frozen
    end
  end

  describe '#form_partial' do
    it 'returns scholarly_works_work_version' do
      expect(form.form_partial).to eq 'data_and_code_work_version'
    end
  end

  describe 'attribute initialization' do
    it "sets the form attributes correctly from the given object's attributes" do
      expect(form).to have_attributes(
        {
          description: 'test description',
          published_date: '2024',
          subtitle: 'test subtitle',
          keyword: ['test keyword'],
          publisher: ['test publisher'],
          related_url: ['test related_url'],
          subject: ['test subject'],
          language: ['test language'],
          based_near: ['test location'],
          source: ['test source'],
          version_name: '1.0.0'
        }
      )
    end
  end

  describe '#save' do
    let(:work) { create(:work, work_type: Work::Types.data_and_code.first) }
    let(:wv) { create(:work_version, :able_to_be_published, work: work) }

    context 'when funders are assigned' do
      before do
        allow(UpdateFundingReference).to receive(:call)
        form.funders = [
          { ror_id: '' },
          { ror_id: '04p491231', name: 'Pennsylvania State University' },
          { ror_id: '021nxhr62', name: 'National Science Foundation' }
        ]
      end

      it 'updates funding references' do
        expect(form.save).to be true
        expect(UpdateFundingReference).to have_received(:call).with(
          work_version: wv,
          ror_ids: %w[04p491231 021nxhr62]
        )
      end
    end

    context 'when funders are assigned and the form is invalid' do
      before do
        allow(UpdateFundingReference).to receive(:call)
        form.description = nil
        form.funders = [{ ror_id: '015w2mp89', name: 'Existing Funder Organization' }]
      end

      it 'does not update funding references' do
        expect(form.save).to be false
        expect(UpdateFundingReference).not_to have_received(:call)
      end
    end

    context 'when funders are not assigned' do
      before do
        allow(UpdateFundingReference).to receive(:call)
      end

      it 'does not modify funding references' do
        expect(form.save).to be true
        expect(UpdateFundingReference).not_to have_received(:call)
      end
    end
  end
end
