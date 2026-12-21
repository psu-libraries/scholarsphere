# frozen_string_literal: true

class RorApiSearchResult
  attr_reader :raw_record

  def initialize(raw_record)
    @raw_record = raw_record
  end

  def name
    # We will determine which name to use by looking for the name marked as 'ror_display'
    raw_record['names'].find { |n| n['types'].include?('ror_display') }&.dig('value')
  end

  def ror_id
    full_id = raw_record['id']
    URI.parse(full_id).path.split('/').reject(&:empty?).last
  end
end
