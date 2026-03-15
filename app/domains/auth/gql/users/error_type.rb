# frozen_string_literal: true

module Auth
  module GQL
    module Users
      class ErrorType < ::Shared::Errors::Type
        graphql_name 'AuthError'

        field :code, ErrorEnum, null: false
      end
    end
  end
end
