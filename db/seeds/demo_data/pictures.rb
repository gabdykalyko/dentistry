# frozen_string_literal: true

module DemoData
  # Faces for the demo dentists, a logo and two rooms for each demo clinic.
  # Runs on every fill, so an already filled server gets new pictures too.
  class Pictures
    def call
      (1..Roster::DENTISTS).each { |number| portrait(number) }
      (1..Roster::CLINICS.size).each { |number| clinic(number) }
    end

    private

    def portrait(number)
      profile = DentistProfile.find_by(id: DemoData.id(:dentist, number))
      path = Images.path('dentists', format('d%02d.jpg', number))
      return unless profile && File.exist?(path)
      return if Images.shows?(profile.photo, path) || !Images.replaceable?(profile.photo)

      profile.update!(photo: Images.upload(path))
      Images.label(profile.photo, path)
    end

    def clinic(number)
      clinic = ::Clinic.find_by(id: DemoData.id(:clinic, number))
      return unless clinic

      logo(clinic, Images.path('logos', format('c%02d.png', number)))
      rooms(clinic, %w[reception room].map { |room| Images.path('clinics', format('c%02d-%s.jpg', number, room)) })
    end

    def logo(clinic, path)
      return if Images.shows?(clinic.logo, path) || !Images.replaceable?(clinic.logo)

      add(clinic, logo: Images.upload(path))
      Images.label(clinic.logo, path)
    end

    # The reception first: the clinic's page shows the first one widest. Both
    # are put back together, so the order holds.
    def rooms(clinic, paths)
      current = clinic.photos.attachments.sort_by(&:id).map { |photo| photo.blob.filename.to_s }
      return if current == paths.map { |path| Images.name(path) } || !current.all? { |n| n.start_with?(Images::MARK) }

      clinic.photos.attachments.to_a.each(&:purge_later)
      clinic.photos.reload
      add(clinic, photos: paths.map { |path| Images.upload(path) })
      clinic.photos.attachments.sort_by(&:id).zip(paths).each { |photo, path| photo.blob.update!(filename: Images.name(path)) }
    end

    # The same cleaning the cabinet's own upload goes through.
    def add(clinic, **files)
      result = Clinics::Services::ClinicImages.new(clinic).add(**files)
      raise "#{clinic.name}: picture refused (#{result})" unless result == :saved
    end
  end
end
