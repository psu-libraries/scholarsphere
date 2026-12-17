# frozen_string_literal: true

class RorApiSearchResult
  attr_reader :name,
              :ror_id

  def initialize(name:, ror_id:)
    @name = name
    @ror_id = ror_id
  end
end
