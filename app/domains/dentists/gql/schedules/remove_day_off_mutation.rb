# frozen_string_literal: true

module Dentists
  module GQL
    module Schedules
      class RemoveDayOffMutation < ::Mutations::BaseMutation
        graphql_name 'RemoveDayOff'

        argument :id, ID, required: true

        field :success, Boolean, null: false

        def resolve(id:)
          dentist = require_current_user!.dentist_profile
          { success: dentist.present? && dentist.days_off.where(id:).delete_all.positive? }
        end
      end
    end
  end
end
