# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ActorMailer do
  let(:actor) { build(:actor) }

  describe '#monthly_stats' do
    context 'when the actor has NO file downloads' do
      subject { described_class.with(actor: actor).monthly_stats }

      its(:message) { is_expected.to be_a(ActionMailer::Base::NullMail) }
    end

    context 'when the actor has file downloads' do
      let(:mail) { described_class.with(actor: actor).monthly_stats }
      let(:mock_presenter) { ActorStatsPresenter.new(actor: actor) }

      before do
        allow(ActorStatsPresenter).to receive(:new).with(any_args).and_return(mock_presenter)
        allow(mock_presenter).to receive(:file_downloads).and_return(3)
      end

      it "sends an email with the depositor's monthly download statistics" do
        expect(mail.subject).to eq('ScholarSphere - Reporting Monthly Downloads and Views')
        expect(mail.to).to contain_exactly(actor.email)
        expect(mail.body.raw_source).to match(/You had 3 new downloads last month/)
      end
    end
  end

  describe '#added_as_editor' do
    subject(:mail) { described_class.with(actor: actor, resource: resource).added_as_editor }

    context 'when given a Collection' do
      let(:resource) { build(:collection, title: 'Some Collection') }

      it 'sends an email to the user' do
        expect(mail.subject).to match(/Edit Access for.*Some Collection/)
        expect(mail.to).to contain_exactly(actor.email)
        expect(mail.from).to contain_exactly(Rails.configuration.contact_email)
        expect(mail.body.raw_source).to match(/Some Collection/)
      end
    end

    context 'when given a Work' do
      let(:resource) { create(:work, has_draft: false, versions_count: 1) }

      before { resource.representative_version.update(title: 'Some Work') }

      it 'sends an email to the user' do
        expect(mail.subject).to match(/Edit Access for.*Some Work/)
        expect(mail.to).to contain_exactly(actor.email)
        expect(mail.from).to contain_exactly(Rails.configuration.contact_email)
        expect(mail.body.raw_source).to match(/Some Work/)
      end
    end
  end

  describe '#work_published' do
    subject(:mail) { described_class.with(actor: actor, resource: resource).work_published }

    let(:resource) { create(:work_version, :initial_draft) }

    it 'sends an email to the user' do
      expect(mail.subject).to match(I18n.t('mailers.actor.work_published.subject'))
      expect(mail.to).to contain_exactly(actor.email)
      expect(mail.from).to contain_exactly(Rails.configuration.contact_email)
      expect(mail.body.raw_source).to match(/#{actor.display_name}/)
      expect(mail.body.raw_source).to match(/was successfully deposited in ScholarSphere/)
    end
  end

  describe '#new_version_of_work_published' do
    subject(:mail) { described_class.with(actor: actor, resource: resource).new_version_of_work_published }

    let(:resource) { create(:work_version) }

    it 'sends an email to the user' do
      expect(mail.subject).to match(I18n.t('mailers.actor.new_version_of_work_published.subject'))
      expect(mail.to).to contain_exactly(actor.email)
      expect(mail.from).to contain_exactly(Rails.configuration.contact_email)
      expect(mail.body.raw_source).to match(/#{actor.display_name}/)
      expect(mail.body.raw_source).to match(/a new version of your work/)
    end
  end

  describe '#curation_requested' do
    subject(:mail) { described_class.with(actor: actor, resource: resource).curation_requested }

    let(:resource) { create(:work_version) }

    it 'sends an email to the user' do
      expect(mail.subject).to match(I18n.t('mailers.actor.curation_requested.subject'))
      expect(mail.to).to contain_exactly(actor.email)
      expect(mail.from).to contain_exactly(Rails.configuration.contact_email)
      expect(mail.body.raw_source).to match(/#{actor.display_name}/)
      expect(mail.body.raw_source).to match(/has been submitted to ScholarSphere curators for review/)
    end
  end

  describe '#human_subjects_curation' do
    subject(:mail) { described_class.with(actor: actor, resource: resource).human_subjects_curation }

    let(:resource) { create(:work_version) }

    it 'sends an email to the user' do
      expect(mail.subject).to match(I18n.t('mailers.actor.human_subjects_curation.subject'))
      expect(mail.to).to contain_exactly(actor.email)
      expect(mail.from).to contain_exactly(Rails.configuration.contact_email)
      expect(mail.body.raw_source).to match(/#{actor.display_name}/)
      expect(mail.body.raw_source).to match(/human participants in your research./)
    end
  end
end
