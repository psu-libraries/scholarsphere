# frozen_string_literal: true

module Dashboard
  module Form
    class PublishController < BaseController
      class DoiIsMintingError < RuntimeError; end

      def edit
        @work_version = WorkVersion
          .includes(file_version_memberships: [:file_resource])
          .find(params[:id])
        authorize(@work_version)
        @resource = deposit_pathway.publish_form(current_user:)
        @permissions = OpenAccessVersion::OawPermissionsService.new(@work_version.identifier.first)
        prevalidate
      end

      def update
        @work_version = WorkVersion.find(params[:id])
        @resource = deposit_pathway.publish_form(current_user:)
        authorize(@work_version)
        @resource.attributes = work_version_params
        @submitted_permissions = oaw_permissions_params

        # If the user clicks the "Publish" button, *and* there are validation
        # errors, we still want to persist any changes to the draft version's
        # db record, while at the same time showing the publish validation errors
        #
        # The easiest way to do this is to immediately save all the form changes
        # against the draft validations, then mark the record as published and
        # save again--this time using the published validations. That way the
        # appropriate error messages will appear on the form when it's re-rendered
        if publish? && allow_publish?
          # WorkVersion#set_thumbnail_selection may be unreliable if the Shrine::ThumbnailJob is delayed
          @resource.set_thumbnail_selection
          @resource.indexing_source = Proc.new { nil }
          @resource.work.under_manual_review = true if @resource.has_large_pdf_file_resource?
          @resource.save
          @resource.publish
          send_email(@work_version)
        elsif curator_action_requested?
          begin
            DepositorRequestService.new(@resource).request_action(
              request_curation?,
              human_subjects: require_curation?
            )
          rescue DepositorRequestService::RequestError => e
            logger.error(e)
            flash[:error] = request_curation? ? t('dashboard.form.publish.curation.error') : t('dashboard.form.publish.remediation.error')
          rescue DepositorRequestService::InvalidResourceError
            render :edit
            return
          end
        end

        validation_context = current_user.admin? ? nil : :user_publish
        process_response(on_error: :edit, validation_context: validation_context) do
          if publish? && @resource.created_by_researcher_metadata_database?
            WorkPublishedWebhookJob.perform_later(@resource.work.uuid)
          end

          if @resource.mint_doi_requested
            deposit_pathway.allows_mint_doi_request? ? MintDoiAsync.call(@resource.work) : flash[:error] = t('dashboard.form.publish.doi.error')
          end
          @resource.mirror_remediated_version_to_files! if validation_context.nil?
        end
      end

      def open_access_version
        work_version = WorkVersion.find(params[:id])
        authorize(work_version, :edit?)

        render json: { id: work_version.id, open_access_version: work_version.open_access_version }
      end

      private

        # @note Validate the work like we're going to publish it, so we can inform the user ahead of time before they
        # actually attempt it. However, we want to be nice and not yell at them for something they _haven't_ seen yet
        # like rights and open access version.
        def prevalidate
          temporarily_publish @resource do
            @resource.validate
            # Rails 7 changed how it handles nested attributes. This removes all nested errors.
            @resource.errors.messages.each_key do |attribute|
              @resource.errors.delete(attribute) if attribute.to_s.include?('work.versions')
            end
            @resource.errors.delete(:rights)
            @resource.errors.delete(:open_access_version)
          end
        end

        # Temporarily mark a resource as published (do not save to the
        # database), allow some actions to be performed in a block, then reset
        # the aasm state back to whatever it was previously.
        def temporarily_publish(resource)
          initial_state = resource.aasm_state
          resource.publish unless resource.published?

          yield
        ensure
          resource.aasm_state = initial_state
        end

        # This controller can be used in two ways, either by a user to publish
        # a new WorkVersion (most common scenario), or by an admin to edit an
        # already published version. When we render the form (and re-render the
        # form with errors) we need to know which action the user is
        # attempting, so we can render the proper buttons.
        helper_method :form_should_publish?
        def form_should_publish?
          not_published = !@resource.published?
          marked_as_published_but_not_persisted =
            @resource.aasm.from_state != :published &&
            @resource.aasm.to_state == :published

          not_published || marked_as_published_but_not_persisted
        end

        def curator_action_requested?
          (request_curation? && !@resource.draft_curation_requested) ||
            (request_accessibility_remediation? && !@resource.accessibility_remediation_requested)
        end

        def send_email(work_version)
          if work_version.version_number == 1
            ActorMailer.with(actor: work_version.depositor, resource: work_version).work_published.deliver_later
          else
            ActorMailer.with(actor: work_version.depositor, resource: work_version).new_version_of_work_published.deliver_later
          end
        end

        def oaw_permissions_params
          params.fetch(:oaw_permissions, {}).permit(
            :accepted_version_rights,
            :published_version_rights,
            :accepted_version_statement,
            :published_version_statement,
            :accepted_version_embargo,
            :published_version_embargo,
            :versions_found
          )
        end

        def work_version_params
          params
            .require(:work_version)
            .permit(:title,
                    :description,
                    :sub_work_type,
                    :program,
                    :degree,
                    :publisher_statement,
                    :subtitle,
                    :rights,
                    :version_name,
                    :open_access_upload,
                    :open_access_version,
                    :open_access_version_mismatched,
                    :published_date,
                    :depositor_agreement,
                    :psu_community_agreement,
                    :accessibility_agreement,
                    :draft_curation_requested,
                    :owner,
                    :manufacturer,
                    :model,
                    :instrument_type,
                    :measured_variable,
                    :available_date,
                    :decommission_date,
                    :related_identifier,
                    :instrument_resource_type,
                    :funding_reference,
                    :funder_ror_id,
                    :funder_name,
                    :sensitive_info_agreement,
                    :accessibility_remediation_requested,
                    :mint_doi_requested,
                    :remediated_version,
                    keyword: [],
                    contributor: [],
                    publisher: [],
                    subject: [],
                    language: [],
                    identifier: [],
                    based_near: [],
                    related_url: [],
                    source: [],
                    creators_attributes: [
                      :id,
                      :actor_id,
                      :_destroy,
                      :display_name,
                      :given_name,
                      :surname,
                      :email,
                      actor_attributes: [
                        :id,
                        :email,
                        :given_name,
                        :surname,
                        :psu_id
                      ]
                    ],
                    work_attributes: [
                      :id,
                      :visibility,
                      :embargoed_until,
                      :contains_human_subjects
                    ])
        end
    end
  end
end
