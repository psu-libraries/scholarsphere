# frozen_string_literal: true

# @abstract Syncs FundingReferences on a WorkVersion for a list of funders.
# Finds existing ResearchOrganizations locally or creates them by verifying
# each ROR ID against the ROR API (falling back gracefully if the ROR API is unavailable).
class UpdateFundingReference
  def self.call(work_version:, funders:, ror_client: RorApiClient.new)
    new(work_version:, funders:, ror_client:).call
  end

  def initialize(work_version:, funders:, ror_client: RorApiClient.new)
    @work_version = work_version
    @funders = normalize_funders(funders)
    @ror_client = ror_client
  end

  def call
    if funders.empty?
      work_version.funding_references.destroy_all
      work_version.funding_references.reload
      return
    end

    organizations = funders.filter_map do |funder|
      find_or_create_organization(funder[:ror_id], funder[:name])
    end

    if organizations.empty?
      work_version.funding_references.destroy_all
    else
      work_version.funding_references.where.not(research_organization_id: organizations.map(&:id)).destroy_all
      organizations.each do |organization|
        work_version.funding_references.find_or_create_by!(research_organization: organization)
      end
    end

    work_version.funding_references.reload
  end

  private

    attr_reader :work_version, :funders, :ror_client

    def normalize_funders(raw_funders)
      seen_ror_ids = Set.new

      Array(raw_funders).each_with_object([]) do |entry, result|
        hash = entry.respond_to?(:to_h) ? entry.to_h : {}
        ror_id = (hash[:ror_id] || hash['ror_id']).to_s.strip
        next if ror_id.blank? || !seen_ror_ids.add?(ror_id.downcase)

        name = (hash[:name] || hash['name']).to_s.strip.presence
        result << { ror_id: ror_id, name: name }
      end
    end

    def find_or_create_organization(ror_id, fallback_name)
      existing = ResearchOrganization.where('LOWER(ror_id) = ?', ror_id.downcase).first
      return existing if existing.present?

      create_from_ror(ror_id, fallback_name)
    end

    def create_from_ror(ror_id, fallback_name)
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
