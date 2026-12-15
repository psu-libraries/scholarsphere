# frozen_string_literal: true

FactoryBot.define do
  factory :research_organization do
    sequence(:ror_id) { |n| format('0%08d', n) }
    name { Faker::University.name }
  end
end
