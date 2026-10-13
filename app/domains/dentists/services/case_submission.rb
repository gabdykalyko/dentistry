# frozen_string_literal: true

module Dentists
  module Services
    # A dentist submitting a clinical case, from the web form or from the app.
    # One place for what both must do the same way:
    # - every photo is cleaned before it is stored (CasePhoto);
    # - a before and an after are required, and the patient's consent;
    # - the first cases go to moderation, later ones publish (initial_status_for).
    class CaseSubmission
      FIELDS = %i[title description service_id visits_count price_from price_to completed_at].freeze

      attr_reader :dentist_case

      # `photos` is a list of { stage:, view:, image: <uploaded file> }.
      def initialize(dentist:, attributes:, photos:, consent:)
        @dentist_case = dentist.dentist_cases.build(attributes.to_h.symbolize_keys.slice(*FIELDS))
        @dentist_case.status = DentistCase.initial_status_for(dentist)
        @dentist_case.consent_confirmed_at = Time.current if consent
        attach(photos)
      end

      def save
        dentist_case.save(context: :submission)
      end

      private

      def attach(photos)
        photos.each_with_index do |row, position|
          upload = row[:image]
          next unless upload.respond_to?(:tempfile)

          photo = dentist_case.photos.build(stage: row[:stage], view: row[:view], position:)
          photo.image.attach(CasePhoto.prepare(upload))
        end
      end
    end
  end
end
