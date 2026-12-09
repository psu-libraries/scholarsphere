# frozen_string_literal: true

class ApplicationMailer < ActionMailer::Base
  helper EmailLinksHelper
  default from: Rails.configuration.no_reply_email
  layout 'mailer'
end
