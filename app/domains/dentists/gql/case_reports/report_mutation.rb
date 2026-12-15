# frozen_string_literal: true

module Dentists
  module GQL
    module CaseReports
      # Reporting a published case from the app: the same CaseReport the site's
      # form files, so a privacy reason takes the case down until a moderator
      # looks (CaseReport#file!). Because of that, the app's way in needs an
      # account and allows a few an hour per account — the site limits the
      # same by address (CaseReportsController).
      class ReportMutation < ::Mutations::BaseMutation
        graphql_name 'ReportCase'

        PER_HOUR = 5

        argument :case_id, ID, required: true
        argument :reason, String, required: true,
                                  description: 'identifiable, no_consent, not_own_work, misleading or other (other needs a comment)'
        argument :comment, String, required: false

        field :success, Boolean, null: false
        field :errors, [::Shared::Errors::Type], null: false

        def resolve(case_id:, reason:, comment: nil)
          reporter = require_current_user!
          return failure('TOO_MANY_REPORTS') if too_many?(reporter)

          dentist_case = DentistCase.approved.find_by(id: case_id)
          return failure('CASE_NOT_FOUND') if dentist_case.nil?

          report = dentist_case.reports.build(reporter:, reason: reason_for(reason), comment: comment.presence)
          return { success: false, errors: validation_errors_for(report.errors) } unless report.valid?

          report.file!
          { success: true, errors: [] }
        end

        private

        def too_many?(reporter)
          CaseReport.where(reporter:, created_at: 1.hour.ago..).count >= PER_HOUR
        end

        # An unknown reason is a validation error, not an exception.
        def reason_for(reason) = CaseReport.reasons.key?(reason) ? reason : nil

        def failure(code) = { success: false, errors: [mutation_error(code:)] }
      end
    end
  end
end
