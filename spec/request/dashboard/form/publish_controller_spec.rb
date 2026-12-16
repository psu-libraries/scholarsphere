# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Dashboard::Form::PublishController, type: :request do
  describe 'PATCH /dashboard/form/work_versions/:id/publish' do
    let(:work_version) { create(:work_version, remediated_version: false) }
    let(:request_params) do
      {
        work_version: {
          remediated_version: '1'
        },
        save_and_exit: '1'
      }
    end
    let!(:pdf_file) { create(:file_resource, :pdf, remediated_version: false) }
    let!(:non_pdf_file) { create(:file_resource, :readme_md, remediated_version: false) }

    before do
      create(:file_version_membership, work_version: work_version, file_resource: pdf_file)
      create(:file_version_membership, work_version: work_version, file_resource: non_pdf_file)
    end

    context 'when the current user is an admin' do
      let(:admin) { create(:user, :admin) }

      before { sign_in admin }

      it 'saves work_version.remediated_version and mirrors remediated_version to associated files' do
        expect(pdf_file.remediated_version).to be false
        expect(non_pdf_file.remediated_version).to be false

        patch dashboard_form_publish_path(work_version), params: request_params

        expect(response).to have_http_status(:redirect)
        expect(work_version.reload.remediated_version).to be true
        expect(pdf_file.reload.remediated_version).to be true
        expect(non_pdf_file.reload.remediated_version).to be true
      end
    end

    context 'when the current user is not an admin' do
      let(:user) { work_version.work.depositor.user }

      before { sign_in user }

      it 'does not mirror remediated_version to files (validation_context :user_publish)' do
        expect(pdf_file.remediated_version).to be false
        expect(non_pdf_file.remediated_version).to be false

        patch dashboard_form_publish_path(work_version), params: request_params

        expect(response).to have_http_status(:redirect)
        expect(pdf_file.reload.remediated_version).to be false
        expect(non_pdf_file.reload.remediated_version).to be false
      end
    end
  end

  describe 'on publish' do
    let(:work_version) do
      create(
        :work_version,
        :able_to_be_published,
        work: build(:work, work_type: 'article'),
        external_app: external_app
      )
    end
    let(:external_app) { ExternalApp.researcher_metadata_database }
    let(:user) { work_version.work.depositor.user }
    let(:request_params) do
      {
        publish: '1',
        work_version: {
          depositor_agreement: '1',
          psu_community_agreement: '1',
          accessibility_agreement: '1',
          sensitive_info_agreement: '1'
        }
      }
    end
    let(:mailer_spy) { instance_spy('MailerSpy') }

    before do
      sign_in user
      allow(WorkPublishedWebhookJob).to receive(:perform_later)
      allow(ActorMailer).to receive(:with).and_return(mailer_spy)
    end

    context 'when external app is the researcher metadata database' do
      it 'enqueues the webhook' do
        patch dashboard_form_publish_path(work_version), params: request_params

        expect(response).to have_http_status(:redirect)
        expect(WorkPublishedWebhookJob).to have_received(:perform_later).with(work_version.work.uuid)
      end
    end

    context 'when the external app is not the researcher metadata database' do
      let(:external_app) { ExternalApp.pdf_accessibility_api }

      it 'does not enqueue the webhook' do
        patch dashboard_form_publish_path(work_version), params: request_params

        expect(response).to have_http_status(:redirect)
        expect(WorkPublishedWebhookJob).not_to have_received(:perform_later)
      end
    end

    context 'when no external app is set' do
      let(:external_app) { nil }

      it 'does not enqueue the webhook' do
        patch dashboard_form_publish_path(work_version), params: request_params

        expect(response).to have_http_status(:redirect)
        expect(WorkPublishedWebhookJob).not_to have_received(:perform_later)
      end
    end

    context 'when the Work Version is the first' do
      let(:new_work) { create(:work_version, :initial_draft) }
      let(:user) { new_work.work.depositor.user }

      it 'sends a Work Published email' do
        patch dashboard_form_publish_path(new_work), params: request_params
        expect(ActorMailer).to have_received(:with).with(actor: user.actor, resource: new_work)
        expect(mailer_spy).to have_received(:work_published)
        expect(mailer_spy).to have_received(:deliver_later)
      end
    end

    context 'when the Work Version is not the first' do
      it 'sends a New Version of Work Published email' do
        patch dashboard_form_publish_path(work_version), params: request_params
        expect(ActorMailer).to have_received(:with).with(actor: user.actor, resource: work_version)
        expect(mailer_spy).to have_received(:new_version_of_work_published)
        expect(mailer_spy).to have_received(:deliver_later)
      end
    end

    context 'when publish fails validation' do
      it 'does not enqueue the webhook' do
        invalid_params = request_params.deep_dup
        invalid_params[:work_version][:description] = ''

        patch dashboard_form_publish_path(work_version), params: invalid_params

        expect(response).to have_http_status(:ok)
        expect(WorkPublishedWebhookJob).not_to have_received(:perform_later)
      end
    end
  end

  describe 'on requesting curation' do
    let(:work_version) do
      create(:work_version, :dataset_able_to_be_published)
    end
    let(:user) { work_version.work.depositor.user }
    let(:request_params) do
      {
        request_curation: '1',
        work_version: {
          depositor_agreement: '1',
          psu_community_agreement: '1',
          accessibility_agreement: '1',
          sensitive_info_agreement: '1'
        }
      }
    end

    let(:mock_drs) { instance_spy('DepositorRequestService') }

    before do
      sign_in user
      allow(mock_drs).to receive(:request_action)
      allow(DepositorRequestService).to receive(:new).and_return(mock_drs)
    end

    it 'calls the DepositorRequestService' do
      patch dashboard_form_publish_path(work_version), params: request_params
      expect(DepositorRequestService).to have_received(:new)
      expect(mock_drs).to have_received(:request_action).with(true, human_subjects: false)
    end

    context 'when the work contains human subjects' do
      before do
        work_version.work.update!(contains_human_subjects: true)
      end

      it 'calls the DepositorRequestService with human_subjects: true' do
        patch dashboard_form_publish_path(work_version), params: request_params
        expect(DepositorRequestService).to have_received(:new)
        expect(mock_drs).to have_received(:request_action).with(true, human_subjects: true)
      end
    end
  end

  describe 'GET /dashboard/form/work_versions/:id/open_access_version' do
    let(:work_version) do
      create(:work_version, open_access_version: OpenAccessVersion::VersionValues::ACCEPTED)
    end

    context 'when the user can edit the work version' do
      let(:user) { work_version.work.depositor.user }

      before { sign_in user }

      it 'returns the open access version payload' do
        get "/dashboard/form/work_versions/#{work_version.id}/open_access_version"

        expect(response).to have_http_status(:ok)
        payload = JSON.parse(response.body)
        expect(payload).to eq(
          'id' => work_version.id,
          'open_access_version' => OpenAccessVersion::VersionValues::ACCEPTED
        )
      end
    end

    context 'when the user cannot edit the work version' do
      let(:user) { create(:user) }

      before { sign_in user }

      it 'returns not found' do
        get "/dashboard/form/work_versions/#{work_version.id}/open_access_version"

        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
