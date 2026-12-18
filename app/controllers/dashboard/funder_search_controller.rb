# frozen_string_literal: true

class Dashboard::FunderSearchController < Dashboard::BaseController
  MIN_QUERY_LENGTH = 3

  def index
    query = params[:q].to_s.strip
    return render json: [] if query.length < MIN_QUERY_LENGTH

    results = ror_api_client.search_by_name(query).map do |result|
      { ror_id: result.ror_id, name: result.name }
    end

    render json: results
  rescue RorApiClient::RorApiError => e
    Rails.logger.error("ROR API funder search failed: #{e.message}")
    render json: { error: I18n.t('dashboard.form.details.funder_search.error') },
           status: :service_unavailable
  end

  private

    def ror_api_client
      @ror_api_client ||= RorApiClient.new
    end
end
