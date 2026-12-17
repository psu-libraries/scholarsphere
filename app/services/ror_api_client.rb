# frozen_string_literal: true

# @abstract A client for connecting with the Research Organization Registry (ROR)'s API (https://ror.readme.io/docs/basics)
# Allows for searching by unique ROR ID, which returns a single organization, or by name, which returns a list

class RorApiClient
  class RorApiError < RuntimeError; end

  # @note ror_id here should be the shortened version that does not include the url
  # eg '015w2mp89' not 'https://ror.org/015w2mp89'
  def search_by_id(ror_id)
    url = "#{base_url}/#{ror_id}"

    response = get(url)
    if response.success?
      json_response = JSON.parse(response.body)
      name = get_display_name(json_response)
      RorApiSearchResult.new(name:, ror_id:)
    elsif response.status == 404
      nil
    else
      raise RorApiError, JSON.parse(response.body)['errors']
    end
  rescue Faraday::Error => e
    raise RorApiError, e.message
  end

  def search_by_name(name)
    url = "#{base_url}?query=#{name}"

    response = get(url)
    if response.success?
      results = []
      json_response = JSON.parse(response.body)
      json_orgs = json_response['items']
      json_orgs.each do |o|
        name = get_display_name(o)
        ror_id = get_ror_id(o)
        results << RorApiSearchResult.new(name:, ror_id:)
      end
      results
    else
      raise RorApiError, JSON.parse(response.body)['errors']
    end
  rescue Faraday::Error => e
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

    def get_display_name(json_org)
      # We will determine which name to use by looking for the name marked as 'ror_display'
      json_org['names'].find { |n| n['types'].include?('ror_display') }['value']
    end

    def get_ror_id(json_org)
      full_id = json_org['id']
      URI.parse(full_id).path.split('/').reject(&:empty?).last
    end
end
