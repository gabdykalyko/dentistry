# frozen_string_literal: true

module Dentists
  module GQL
    module Schedules
      class RemoveDayOffMutation < ::Mutations::BaseMutation
        graphql_name 'RemoveDayOff'

        argument :id, ID, required: true

        field :success, Boolean, null: false

        def resolve(id:)
          { success: ::Dentists::Services::DaysOff.new(require_current_user!.dentist_profile).remove?(id) }
        end
      end
    end
  end
end
