# frozen_string_literal: true

ResearchOrganization.find_or_create_by!(ror_id: ResearchOrganization::PENN_STATE_ROR_ID) do |org|
  org.name = ResearchOrganization::PENN_STATE_NAME
end
