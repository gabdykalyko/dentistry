# frozen_string_literal: true

module Appointments
  module GQL
    module Reviews
      # Reporting a published review from the app, signed in or not: the same
      # ReviewReport the site's form files. Nothing is hidden by it; a
      # moderator decides.
      class ReportMutation < ::Mutations::BaseMutation
        graphql_name 'ReportReview'

        argument :review_id, ID, required: true
        argument :reason, String, required: true,
                                  description: 'personal_data, offensive, not_a_visit, spam or other (other needs a comment)'
        argument :comment, String, required: false

        field :success, Boolean, null: false
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(review_id:, reason:, comment: nil)
          review = Review.visible.find_by(id: review_id)
          return { success: false, errors: [mutation_error(code: 'REVIEW_NOT_FOUND')] } if review.nil?

          report = ReviewReport.file(review:, reporter: current_user, reason:, comment:)
          return { success: true, errors: [] } if report.persisted?

          { success: false, errors: validation_errors_for(report.errors) }
        end
      end
    end
  end
end
