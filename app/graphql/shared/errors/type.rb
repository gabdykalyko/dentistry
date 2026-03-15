# frozen_string_literal: true

module Shared
  module Errors
    class Type < Types::BaseObject
      field :code, String, null: false
      field :field, String, null: true
    end
  end
end
