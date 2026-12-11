# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CurationTaskClient do
  describe '.send_curation' do
    let(:work_version) { create(:work_version,
                                uuid: uuid,
                                title: 'Test Submission')
    }
    let(:depositor) { create(:actor, psu_id: 'abc1234', display_name: 'Test Depositor') }
    let(:work) { create(:work, uuid: uuid, deposited_at: deposited_time, embargoed_until: embargo) }
    let(:deposited_time) { Time.new(2024, 2, 8, 10, 30, 0) }
    let(:uuid) { '8d7eb165-25e0-4b60-8c94-8dc63ae6989f' }
    let(:expected_record) {
      { ID: uuid,
        'Submission Title': 'Test Submission',
        'Submission Link': "https://scholarsphere.psu.edu/resources/#{uuid}",
        Depositor: 'abc1234',
        'Depositor Name': 'Test Depositor',
        'Deposit Date': deposited_time,
        Labels: labels }
    }

    before do
      allow(WorkVersion).to receive(:find).with(work_version.id).and_return(work_version)
      depositor.deposited_works << [work]
      work.versions << [work_version]
    end

    context 'when the work is not embargoed' do
      let(:embargo) { nil }
      let(:labels) { ['Curation Requested'] }

      it 'creates a submission record in Airtable' do
        expect(Submission).to receive(:create).with(expected_record)

        described_class.send_curation(work_version.id, requested: true)

        work_version.reload

        expect(work_version.sent_for_curation_at).to be_within(1.minute).of(Time.zone.now)
      end
    end

    context 'when the work is embargoed' do
      let(:embargo) { 3.years.from_now }
      let(:labels) { ['Curation Requested', 'Embargoed'] }

      it 'creates a submission record in Airtable' do
        expect(Submission).to receive(:create).with(expected_record)
        described_class.send_curation(work_version.id, requested: true)
        work_version.reload

        expect(work_version.sent_for_curation_at).to be_within(1.minute).of(Time.zone.now)
      end
    end

    context 'when the work contains human subjects' do
      let(:embargo) { nil }
      let(:labels) { ['Curation Requested', 'Human Subjects'] }

      it 'creates a submission record in Airtable' do
        expect(Submission).to receive(:create).with(expected_record)
        described_class.send_curation(work_version.id, requested: true, human_subjects: true)
        work_version.reload

        expect(work_version.sent_for_curation_at).to be_within(1.minute).of(Time.zone.now)
      end
    end

    context 'when accessibility remediation is requested' do
      let(:embargo) { nil }
      let(:labels) { ['Accessibility Remediation Requested'] }

      it 'creates a submission record in Airtable' do
        expect(Submission).to receive(:create).with(expected_record)

        described_class.send_curation(work_version.id, remediation_requested: true)

        work_version.reload

        expect(work_version.sent_for_curation_at).to be_within(1.minute).of(Time.zone.now)
      end
    end

    context 'when curation was not requested' do
      let(:embargo) { nil }
      let(:labels) { [] }

      it 'creates a submission record in Airtable' do
        expect(Submission).to receive(:create).with(expected_record)

        described_class.send_curation(work_version.id)
        work_version.reload

        expect(work_version.sent_for_curation_at).to be_within(1.minute).of(Time.zone.now)
      end
    end

    context 'when the work version has a large pdf file resource' do
      let(:embargo) { nil }
      let(:labels) { ['Large PDF'] }

      before { allow(work_version).to receive(:has_large_pdf_file_resource?).and_return(true) }

      it 'creates a submission record in Airtable' do
        expect(Submission).to receive(:create).with(expected_record)
        described_class.send_curation(work_version.id)
        work_version.reload

        expect(work_version.sent_for_curation_at).to be_within(1.minute).of(Time.zone.now)
      end
    end

    context 'when the work version does not have a large pdf file resource' do
      let(:embargo) { nil }
      let(:labels) { [] }

      before { allow(work_version).to receive(:has_large_pdf_file_resource?).and_return(false) }

      it 'creates a submission record in Airtable' do
        expect(Submission).to receive(:create).with(expected_record)
        described_class.send_curation(work_version.id)
        work_version.reload

        expect(work_version.sent_for_curation_at).to be_within(1.minute).of(Time.zone.now)
      end
    end

    context 'when the work version is an open access upload' do
      let(:embargo) { nil }
      let(:labels) { ['AC02'] }

      before { allow(work_version).to receive(:open_access_upload_active?).and_return(true) }

      it 'creates a submission record in Airtable' do
        expect(Submission).to receive(:create).with(expected_record)
        described_class.send_curation(work_version.id)
        work_version.reload
        expect(work_version.sent_for_curation_at).to be_within(1.minute).of(Time.zone.now)
      end
    end

    context 'when the work version is not an open access upload' do
      let(:embargo) { nil }
      let(:labels) { [] }

      before { allow(work_version).to receive(:open_access_upload_active?).and_return(false) }

      it 'creates a submission record in Airtable' do
        expect(Submission).to receive(:create).with(expected_record)
        described_class.send_curation(work_version.id)
        work_version.reload
        expect(work_version.sent_for_curation_at).to be_within(1.minute).of(Time.zone.now)
      end
    end

    context 'when a previous version is found in Airtable' do
      let(:embargo) { nil }
      let(:labels) { ['Updated Version'] }

      it 'creates a submission record in Airtable' do
        expect(Submission).to receive(:create).with(expected_record)

        described_class.send_curation(work_version.id, updated_version: true)
        work_version.reload

        expect(work_version.sent_for_curation_at).to be_within(1.minute).of(Time.zone.now)
      end
    end

    context 'when there is an Airrecord error' do
      before do
        allow(Submission).to receive(:create).with(expected_record).and_raise(Airrecord::Error)
      end

      let(:embargo) { nil }
      let(:labels) { [] }

      it 'creates a submission record in Airtable' do
        expect {
          described_class.send_curation(work_version.id)
        }.to raise_error(CurationTaskClient::CurationError)
        work_version.reload

        expect(work_version.sent_for_curation_at).to be_nil
      end
    end

    context 'when a Airtable record is successfully created' do
      let(:mailer_spy) { instance_spy('MailerSpy') }
      let(:embargo) { nil }
      let(:labels) { ['Curation Requested'] }

      before do
        allow(ActorMailer).to receive(:with).and_return(mailer_spy)
      end

      it 'sends a Mailer :curation_requested email' do
        expect(Submission).to receive(:create).with(expected_record)
        described_class.send_curation(work_version.id, requested: true)
        expect(ActorMailer).to have_received(:with).with(actor: depositor, resource: work_version)
        expect(mailer_spy).to have_received(:curation_requested)
        expect(mailer_spy).to have_received(:deliver_later)
      end

      context 'when the dataset contains human subjects' do
        let(:labels) { ['Curation Requested', 'Human Subjects'] }

        before do
          work.update!(contains_human_subjects: true, work_type: 'dataset')
        end

        it 'sends a :human_subjects_curation email instead of the standard :curation_requested one' do
          expect(Submission).to receive(:create).with(expected_record)
          described_class.send_curation(work_version.id, requested: true, human_subjects: true)
          expect(ActorMailer).to have_received(:with).with(actor: depositor, resource: work_version)
          expect(mailer_spy).to have_received(:human_subjects_curation)
          expect(mailer_spy).to have_received(:deliver_later)
        end
      end
    end

    context 'when a Airtable record is not able to be completed' do
      let(:mailer_spy) { instance_spy('MailerSpy') }
      let(:embargo) { nil }
      let(:labels) { [] }

      before do
        allow(ActorMailer).to receive(:with).and_return(mailer_spy)
      end

      it 'does not send a Mailer email about curation' do
        expect {
          described_class.send_curation(work_version.id)
        }.to raise_error(CurationTaskClient::CurationError)
        expect(ActorMailer).not_to have_received(:with).with(actor: depositor, resource: work_version)
        expect(mailer_spy).not_to have_received(:curation_requested)
        expect(mailer_spy).not_to have_received(:deliver_later)
      end
    end
  end

  describe '.find_all' do
    let!(:work) { create(:work, versions_count: 2) }
    let(:task1) { instance_double 'Submission',
                                  fields: { 'ID' => work.versions.first.uuid },
                                  id: 'table_id_1'}
    let(:task2) { instance_double 'Submission',
                                  fields: { 'ID' => work.versions.second.uuid },
                                  id: 'table_id_1'}

    before do
      allow(Submission).to receive(:all).with(filter: "{ID} = '#{work.versions.first.uuid}'").and_return([task1])
      allow(Submission).to receive(:all).with(filter: "{ID} = '#{work.versions.second.uuid}'").and_return([task2])
    end

    it 'finds a record if it is in Airtable' do
      expect(Submission).to receive(:all).twice

      described_class.find_all(work.id)
    end
  end
end
