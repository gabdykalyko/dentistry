# frozen_string_literal: true

module Clinics
  module Services
    # A clinic's logo and photos from the cabinet, cleaned like a case photo
    # (no GPS, no phone, a random name) before they are stored.
    class ClinicImages
      # As many as the clinic's page shows.
      MAX_PHOTOS = 3
      MAX_BYTES = 15.megabytes

      def initialize(clinic)
        @clinic = clinic
      end

      # :saved, :missing, :not_a_photo, :too_big or :too_many.
      def add(logo: nil, photos: nil)
        uploads = [logo, *photos].compact_blank
        return :missing if uploads.empty?
        return :too_big if uploads.any? { |upload| upload.size > MAX_BYTES }
        return :too_many if @clinic.photos.count + Array(photos).compact_blank.size > MAX_PHOTOS

        cleaned = uploads.map { |upload| Dentists::Services::CasePhoto.prepare(upload) }
        return :not_a_photo if cleaned.any? { |file| file[:identify] == false }

        attach(cleaned, logo: logo.present?)
        :saved
      end

      def remove(attachment_id)
        attachment = [@clinic.logo.attachment, *@clinic.photos.attachments].compact.find { |item| item.id.to_s == attachment_id.to_s }
        attachment&.purge
      end

      private

      def attach(files, logo:)
        files = files.map { |file| file.merge(filename: file[:filename].sub('case-photo', 'clinic')) }
        @clinic.logo.attach(files.shift) if logo
        files.each { |file| @clinic.photos.attach(file) }
      end
    end
  end
end
