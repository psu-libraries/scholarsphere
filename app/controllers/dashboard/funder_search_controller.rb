# frozen_string_literal: true

module Dashboard
  class FunderSearchController < BaseController
    MIN_QUERY_LENGTH = 3

    rescue_from RorApiClient::RorApiError, with: :handle_ror_error

    def index
      query = params[:q].to_s.strip
      results = query.length < MIN_QUERY_LENGTH ? [] : search_funders(query)
      render json: results
    end

    private

      def search_funders(query)
        RorApiClient.new.search_by_name(query).map do |result|
          { ror_id: result.ror_id, name: result.name }
        end
      end

      def handle_ror_error(error)
        Rails.logger.error("ROR API funder search failed: #{error.message}")
        render json: { error: I18n.t('dashboard.form.details.funder_search.error') },
               status: :service_unavailable
      end
  end
end
