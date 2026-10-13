# frozen_string_literal: true

module Appointments
  module GQL
    module Reviews
      # A review from the app: the same entitlement as the site's form — the
      # patient's own completed appointment, once — and the same model rules
      # (rating range, known tags, a target the visit involved).
      class CreateMutation < ::Mutations::BaseMutation
        graphql_name 'CreateReview'

        argument :appointment_id, ID, required: true
        argument :target, String, required: true, description: '"dentist" or "clinic"'
        argument :rating, Integer, required: true
        argument :body, String, required: false
        argument :tags, [String], required: false

        field :success, Boolean, null: false
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(appointment_id:, target:, rating:, body: nil, tags: [])
          appointment = Appointment.completed.find_by(id: appointment_id, patient: require_current_user!)
          return failure('APPOINTMENT_NOT_FOUND') if appointment.nil?
          return failure('ALREADY_REVIEWED') if appointment.review.present?

          review = appointment.build_review(author: appointment.patient, reviewable: reviewable(appointment, target),
                                            rating:, body:, tags:)
          return { success: true, errors: [] } if review.save

          { success: false, errors: validation_errors_for(review.errors) }
        end

        private

        def reviewable(appointment, target)
          target == 'clinic' ? appointment.clinic : appointment.dentist_profile
        end

        def failure(code)
          { success: false, errors: [mutation_error(code:)] }
        end
      end
    end
  end
end
