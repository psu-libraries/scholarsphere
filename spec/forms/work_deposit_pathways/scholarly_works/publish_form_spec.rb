# frozen_string_literal: true

require 'rails_helper'
require_relative '../_shared_examples_for_work_deposit_pathway_form'

RSpec.describe WorkDepositPathway::ScholarlyWorks::PublishForm, type: :model do
  subject(:form) { described_class.new(wv) }

  let(:wv) { build(:work_version) }

  describe '#form_partial' do
    it 'returns scholarly_works_work_version' do
      expect(form.form_partial).to eq 'scholarly_works_work_version'
    end
  end
end
