# frozen_string_literal: true

FactoryBot.define do
  factory :authorship_affiliation do
    authorship
    research_organization
  end
end
