# frozen_string_literal: true

# Preview all emails at http://localhost:3000/rails/mailers/auto_remediation_mailer
class IncidentMailerPreview < ActionMailer::Preview
  def acknowledgment
    inc = Incident.new(name: 'Test user', email: 'test@psu.edu')
    IncidentMailer.acknowledgment(inc)
  end
end
