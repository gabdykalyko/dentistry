# frozen_string_literal: true

require 'vips'

# Photos for case specs, built in memory so no binary fixture lives in the repo.
# The JPEG carries an EXIF block naming the camera, the kind of metadata a phone
# writes and the upload must not keep.
module CasePhotoFixtures
  CAMERA = 'SecretPhone'

  def jpeg_with_exif(width: 64, height: 48)
    image = Vips::Image.black(width, height).add(120).cast(:uchar).bandjoin([90, 60])
    image = image.copy
    image.set_type(Vips::BLOB_TYPE, 'exif-data', exif_blob(CAMERA))
    image.write_to_buffer('.jpg', strip: false)
  end

  def photo_upload(bytes = jpeg_with_exif, filename: 'Иванов_до.jpg', content_type: 'image/jpeg')
    file = Tempfile.new(['case-photo', File.extname(filename)])
    # Held until the example ends: a collected Tempfile deletes its file, and
    # the upload only holds the path.
    (@case_photo_tempfiles ||= []) << file
    file.binmode
    file.write(bytes)
    file.rewind
    Rack::Test::UploadedFile.new(file.path, content_type, true, original_filename: filename)
  end

  private

  # "Exif\0\0", a little-endian TIFF header and one IFD with a Make tag.
  def exif_blob(make)
    value = "#{make}\0".b
    ifd = [1, 0x010F, 2, value.bytesize, 26].pack('vvvVV') + [0].pack('V')
    "Exif\0\0".b + 'II'.b + [42, 8].pack('vV') + ifd + value
  end
end

RSpec.configure do |config|
  config.include CasePhotoFixtures
end
