# frozen_string_literal: true

# @abstract Syncs a single FundingReference on a WorkVersion for a given ROR ID.
# Finds an existing ResearchOrganization locally or creates one by verifying the
# ROR ID against the ROR API (falling back gracefully if the ROR API is unavailable).
class UpdateFundingReference
  def self.call(work_version:, ror_id:, fallback_name: nil, ror_client: RorApiClient.new)
    new(work_version:, ror_id:, fallback_name:, ror_client:).call
  end

  def initialize(work_version:, ror_id:, fallback_name: nil, ror_client: RorApiClient.new)
    @work_version = work_version
    @ror_id = ror_id.to_s.strip.presence
    @fallback_name = fallback_name.to_s.strip.presence
    @ror_client = ror_client
  end

  def call
    if ror_id.blank?
      work_version.funding_references.destroy_all
      work_version.funding_references.reload
      return
    end

    organization = find_or_create_organization
    return if organization.nil?

    work_version.funding_references.where.not(research_organization_id: organization.id).destroy_all
    work_version.funding_references.find_or_create_by!(research_organization: organization)
    work_version.funding_references.reload
  end

  private

    attr_reader :work_version, :ror_id, :fallback_name, :ror_client

    def find_or_create_organization
      existing = ResearchOrganization.where('LOWER(ror_id) = ?', ror_id.downcase).first
      return existing if existing.present?

      create_from_ror
    end

    def create_from_ror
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
      return nil if fallback_name.blank?

      ResearchOrganization.find_or_create_by!(ror_id: ror_id) do |org|
        org.name = fallback_name
      end
    end
end
