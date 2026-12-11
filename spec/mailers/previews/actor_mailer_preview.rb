# frozen_string_literal: true

# Preview all emails at http://localhost:3000/rails/mailers/actor_mailer
class ActorMailerPreview < ActionMailer::Preview
  def monthly_stats
    ActorMailer.with(actor: Actor.first).monthly_stats
  end

  def added_as_editor
    ActorMailer.with(actor: Actor.first, resource: Work.last).added_as_editor
  end

  def work_published
    ActorMailer.with(actor: Actor.first, resource: Work.last).work_published
  end

  def new_version_of_work_published
    ActorMailer.with(actor: Actor.first, resource: WorkVersion.last).new_version_of_work_published
  end

  def curation_requested
    ActorMailer.with(actor: Actor.first, resource: Work.last).curation_requested
  end

  def human_subjects_curation
    ActorMailer.with(actor: Actor.first, resource: Work.last).human_subjects_curation
  end
end
