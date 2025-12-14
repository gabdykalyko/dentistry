# frozen_string_literal: true

module Clinics
  class ClinicType < Types::BaseObject
    field :id, ID, null: false
    field :name, String, null: false
    field :description, String
    field :address, String, null: false
    field :city, String, null: false
    field :phone, String, null: false
    field :email, String, null: false
    field :status, String, null: false

    field :created_at, GraphQL::Types::ISO8601DateTime, null: false
  end
end
