# frozen_string_literal: true

# @abstract Syncs FundingReferences on a WorkVersion for a list of ROR IDs.
# Finds existing ResearchOrganizations locally or creates them by verifying
# each ROR ID against the ROR API.
class UpdateFundingReference
  def self.call(work_version:, ror_ids:, ror_client: RorApiClient.new)
    new(work_version:, ror_ids:, ror_client:).call
  end

  def initialize(work_version:, ror_ids:, ror_client: RorApiClient.new)
    @work_version = work_version
    @ror_ids = Array(ror_ids).map { |id| id.to_s.strip }.compact_blank.uniq(&:downcase)
    @ror_client = ror_client
  end

  def call
    organizations = ror_ids.filter_map do |ror_id|
      find_or_create_organization(ror_id)
    end

    work_version.research_organizations = organizations
    work_version.funding_references.reload
  end

  private

    attr_reader :work_version, :ror_ids, :ror_client

    def find_or_create_organization(ror_id)
      existing = ResearchOrganization.where('LOWER(ror_id) = ?', ror_id.downcase).first
      return existing if existing.present?

      create_from_ror(ror_id)
    end

    def create_from_ror(ror_id)
      ror_result = ror_client.find_by_id(ror_id)

      if ror_result.nil?
        Rails.logger.warn("ROR ID #{ror_id} was not found in the ROR API")
        return nil
      end

      ResearchOrganization.find_or_create_by!(ror_id: ror_result.ror_id) do |org|
        org.name = ror_result.name
      end
    rescue RorApiClient::RorApiError => e
      Rails.logger.error("ROR API lookup failed for ROR ID #{ror_id}: #{e.message}")
      nil
    end
end
