# frozen_string_literal: true

module EmailLinksHelper
  def documentation_url
    ApplicationMailer::DOCUMENTATION_URL
  end

  def department_website_url
    ApplicationMailer::DEPARTMENT_WEBSITE_URL
  end

  def schedule_page_url
    ApplicationMailer::SCHEDULE_PAGE_URL
  end
end
