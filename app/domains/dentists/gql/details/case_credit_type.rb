# frozen_string_literal: true

module Dentists
  module GQL
    module Details
      # Whose photos a case shows, when they are not the dentist's own.
      class CaseCreditType < ::Types::BaseObject
        graphql_name 'CaseCredit'

        field :authors, String, null: false
        field :article, String, null: false
        field :url, String, null: false
        field :licence, String, null: false
        field :licence_url, String, null: false
      end
    end
  end
end
