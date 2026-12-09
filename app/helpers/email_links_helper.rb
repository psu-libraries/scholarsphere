# frozen_string_literal: true

module EmailLinksHelper
  DOCUMENTATION_URL = 'https://docs.scholarsphere.psu.edu/'
  DEPARTMENT_WEBSITE_URL = 'https://libraries.psu.edu/about/departments/research-data-stewardship'
  SCHEDULE_PAGE_URL = 'https://bookings.cloud.microsoft/book/ResearchDataStewardshipServices@PennStateOffice365.onmicrosoft.com'

  def documentation_url
    DOCUMENTATION_URL
  end

  def department_website_url
    DEPARTMENT_WEBSITE_URL
  end

  def schedule_page_url
    SCHEDULE_PAGE_URL
  end
end
