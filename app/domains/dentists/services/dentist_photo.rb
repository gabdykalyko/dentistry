# frozen_string_literal: true

module Dentists
  module Services
    # A dentist's portrait, made safe and uniform before it is stored. The same
    # treatment as a case photo (CasePhoto): the type is read from the bytes,
    # the image is turned upright and re-encoded without its metadata (GPS, the
    # phone, the time) under a random name. On top of that it is cropped to a
    # square around the face — libvips' attention crop finds the busiest part
    # of the frame, which in a portrait is the face — so every card, round
    # avatar and list photo frames the person the same way.
    #
    # Anything that is not a photo is refused the same way as there.
    class DentistPhoto
      EDGE = 1000
      FORMATS = CasePhoto::FORMATS

      def self.prepare(upload)
        new(upload).call
      end

      def initialize(upload)
        @upload = upload
      end

      def call
        content_type = Marcel::MimeType.for(@upload.tempfile)
        extension = FORMATS[content_type]
        return CasePhoto.rejected unless extension && !CasePhoto.too_many_pixels?(@upload.tempfile.path)

        processed = ImageProcessing::Vips.source(@upload.tempfile.path)
                                         .loader(fail_on: :truncated)
                                         .resize_to_fill(EDGE, EDGE, crop: :attention)
                                         .convert(extension)
                                         .saver(strip: true, quality: 85)
                                         .call

        { io: processed, filename: "dentist-photo-#{SecureRandom.hex(6)}.#{extension}", content_type: }
      rescue Vips::Error, ImageProcessing::Error
        CasePhoto.rejected
      end
    end
  end
end
