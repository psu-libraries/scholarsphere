# frozen_string_literal: true

class ApplicationMailer < ActionMailer::Base
  helper EmailLinksHelper
  default from: Rails.configuration.no_reply_email
  layout 'mailer'

  DOCUMENTATION_URL = 'https://docs.scholarsphere.psu.edu/'
  DEPARTMENT_WEBSITE_URL = 'https://libraries.psu.edu/about/departments/research-data-stewardship'
  SCHEDULE_PAGE_URL = 'https://bookings.cloud.microsoft/book/ResearchDataStewardshipServices@PennStateOffice365.onmicrosoft.com'
end
