# frozen_string_literal: true

module DemoData
  # The generated pictures (demo_data/images): portraits of people who do not
  # exist, clinic rooms and logos, before/after teeth marked «Пример».
  #
  # A stored demo picture is named after the content of its source file, so a
  # later fill can tell what is already in place from what has been redrawn,
  # and never touches a picture somebody uploaded by hand.
  module Images
    DIR = File.join(__dir__, 'images')
    MARK = 'demo-'

    module_function

    def path(*parts)
      File.join(DIR, *parts)
    end

    def name(path)
      "#{MARK}#{Digest::SHA256.file(path).hexdigest.first(16)}#{File.extname(path)}"
    end

    def upload(path)
      ActionDispatch::Http::UploadedFile.new(tempfile: File.open(path), filename: File.basename(path),
                                             type: Marcel::MimeType.for(Pathname(path)))
    end

    def shows?(attachment, path)
      attachment.attached? && attachment.blob.filename.to_s == name(path)
    end

    # Nothing there, or something an earlier fill put there.
    def replaceable?(attachment)
      !attachment.attached? || attachment.blob.filename.to_s.start_with?(MARK)
    end

    # The models rename what they clean, so the name is set afterwards.
    def label(attachment, path)
      attachment.blob.update!(filename: name(path))
    end
  end
end
