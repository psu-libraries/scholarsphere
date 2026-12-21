# frozen_string_literal: true

# @abstract A client for connecting with the Research Organization Registry (ROR)'s API (https://ror.readme.io/docs/basics)
# Allows for searching by unique ROR ID, which returns a single organization, or by name, which returns a list

class RorApiClient
  class RorApiError < RuntimeError; end

  # @note ror_id here should be the shortened version that does not include the url
  # eg '015w2mp89' not 'https://ror.org/015w2mp89'
  def find_by_id(ror_id)
    url = "#{base_url}/#{ERB::Util.url_encode(ror_id.to_s)}"

    response = get(url)
    if response.success?
      raw_record = JSON.parse(response.body)
      RorApiSearchResult.new(raw_record)
    elsif response.status == 404
      nil
    else
      raise RorApiError, parse_error_message(response)
    end
  rescue Faraday::Error,
         JSON::ParserError,
         URI::InvalidURIError => e
    raise RorApiError, e.message
  end

  def search_by_name(name)
    url = "#{base_url}?query=#{ERB::Util.url_encode(name.to_s)}"

    response = get(url)
    if response.success?
      results = []
      json_response = JSON.parse(response.body)
      json_orgs = json_response['items']
      json_orgs.map do |o|
        results << RorApiSearchResult.new(o)
      end
      results
    else
      raise RorApiError, parse_error_message(response)
    end
  rescue Faraday::Error,
         JSON::ParserError,
         URI::InvalidURIError => e
    raise RorApiError, e.message
  end

  private

    def base_url
      'https://api.ror.org/v2/organizations'
    end

    def get(url)
      Faraday.get(url) do |req|
        req.headers['Accept'] = 'application/json'
      end
    end

    def parse_error_message(response)
      JSON.parse(response.body)['errors']
    rescue JSON::ParserError
      "ROR API returned status #{response.status}"
    end
end
