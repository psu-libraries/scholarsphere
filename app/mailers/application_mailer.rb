# frozen_string_literal: true

class ApplicationMailer < ActionMailer::Base
  include Rails.application.routes.url_helpers

  default from: Rails.configuration.no_reply_email
  layout 'mailer'

  CONTACT_PAGE = Rails.application.routes.url_helpers.new_incident_path
  CURATION_POLICY_PAGE = "#{Rails.application.routes.url_helpers.policies_path}#curation-policy".freeze
  DASHBOARD = Rails.application.routes.url_helpers.dashboard_root_path
  DOCUMENTATION = 'https://docs.scholarsphere.psu.edu/'
  DEPARTMENT_WEBSITE = 'https://libraries.psu.edu/about/departments/research-data-stewardship'
  SCHEDULE_PAGE = 'https://bookings.cloud.microsoft/book/ResearchDataStewardshipServices@PennStateOffice365.onmicrosoft.com'
end
