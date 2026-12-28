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
    # that is not a photo, or cannot be read to the end, becomes REJECTED, which
    # the model refuses: handing the upload back let its name decide the type.
    class CasePhoto
      MAX_EDGE = 2400
      # A 64 MP phone fits; a small file that unpacks into gigabytes does not.
      MAX_PIXELS = 65_000_000
      FORMATS = { 'image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp' }.freeze

      def self.rejected
        { io: StringIO.new('-'), filename: 'not-a-photo', content_type: 'application/octet-stream', identify: false }
      end

      # Read from the header, before anything is decoded.
      def self.too_many_pixels?(path)
        image = Vips::Image.new_from_file(path)
        image.width * image.height > MAX_PIXELS
      end

      def self.prepare(upload)
        new(upload).call
      end

      def initialize(upload)
        @upload = upload
      end

      def call
        content_type = Marcel::MimeType.for(@upload.tempfile)
        extension = FORMATS[content_type]
        return self.class.rejected unless extension && !self.class.too_many_pixels?(@upload.tempfile.path)

        processed = ImageProcessing::Vips.source(@upload.tempfile.path)
                                         .loader(fail_on: :truncated)
                                         .resize_to_limit(MAX_EDGE, MAX_EDGE)
                                         .convert(extension)
                                         .saver(strip: true, quality: 85)
                                         .call

        { io: processed, filename: "case-photo-#{SecureRandom.hex(6)}.#{extension}", content_type: }
      rescue Vips::Error, ImageProcessing::Error
        self.class.rejected
      end
    end
  end
end
