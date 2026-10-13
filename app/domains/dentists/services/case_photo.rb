# frozen_string_literal: true

module Dentists
  module Services
    # Makes an uploaded case photo safe to store. What a phone produces carries
    # GPS coordinates, the phone model and the time, and a file name that is
    # often the patient's name. The stored original is re-encoded without any of
    # that: rotated upright first (the rotation lives in the metadata about to be
    # dropped), capped in size, and renamed.
    #
    # The type is read from the bytes, not from the browser's claim. Anything
    # that is not a photo comes back untouched, for the model to reject.
    class CasePhoto
      MAX_EDGE = 2400
      FORMATS = { 'image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp' }.freeze

      def self.prepare(upload)
        new(upload).call
      end

      def initialize(upload)
        @upload = upload
      end

      def call
        content_type = Marcel::MimeType.for(@upload.tempfile)
        extension = FORMATS[content_type]
        return @upload unless extension

        processed = ImageProcessing::Vips.source(@upload.tempfile.path)
                                         .resize_to_limit(MAX_EDGE, MAX_EDGE)
                                         .convert(extension)
                                         .saver(strip: true, quality: 85)
                                         .call

        { io: processed, filename: "case-photo-#{SecureRandom.hex(6)}.#{extension}", content_type: }
      end
    end
  end
end
