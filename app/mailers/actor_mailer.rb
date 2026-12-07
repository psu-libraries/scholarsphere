# frozen_string_literal: true

class ActorMailer < ApplicationMailer
  before_action :set_common_constants, :set_actor
  before_action :set_resource,
                only: [:added_as_editor, :work_published, :new_version_of_work_published, :curation_requested]

  def monthly_stats(month: Time.zone.now.last_month)
    @presenter = ActorStatsPresenter.new(
      actor: params[:actor],
      beginning_at: month.beginning_of_month,
      ending_at: month.end_of_month
    )
    return if @presenter.file_downloads.zero?

    mail(
      to: @presenter.actor.email,
      subject: ::I18n.t('mailers.actor.monthly_stats.subject')
    )
  end

  def added_as_editor
    mail(
      to: @actor.email,
      from: Rails.configuration.contact_email,
      subject: ::I18n.t('mailers.actor.added_as_editor.subject', title: @decorated_resource.title.truncate(30))
    )
  end

  def work_published
    mail(
      to: @actor.email,
      from: Rails.configuration.contact_email,
      subject: ::I18n.t('mailers.actor.work_published.subject')
    )
  end

  def new_version_of_work_published
    mail(
      to: @actor.email,
      from: Rails.configuration.contact_email,
      subject: ::I18n.t('mailers.actor.new_version_of_work_published.subject')
    )
  end

  def curation_requested
    mail(
      to: @actor.email,
      from: Rails.configuration.contact_email,
      subject: ::I18n.t('mailers.actor.curation_requested.subject')
    )
  end

  private

    def set_actor
      @actor = params[:actor]
    end

    def set_common_constants
      @contact_page = CONTACT_PAGE
      @curation_policy = CURATION_POLICY_PAGE
      @dashboard = DASHBOARD
      @department_website = DEPARTMENT_WEBSITE
      @documentation = DOCUMENTATION
      @schedule_page = SCHEDULE_PAGE
    end

    def set_resource
      @resource = params[:resource]
      @decorated_resource = ResourceDecorator.decorate(@resource)
      @resource_path = resource_path(@decorated_resource.uuid)
    end
end
