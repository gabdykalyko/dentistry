# frozen_string_literal: true

module DemoData
  # Clinics with their owners, hours and prices, the dentists who work there
  # with their schedules and portfolio, and the patients who book them.
  class People
    def initialize(now: Time.current)
      @now = now
    end

    def call
      clinics = Roster::CLINICS.each_with_index.map { |spec, index| clinic(spec, index + 1) }
      (1..Roster::DENTISTS).each { |number| dentist(number, clinics) }
      (1..Roster::PATIENTS).each { |number| patient(number) }
      cases
    end

    private

    attr_reader :now

    def user(kind, number, female:)
      DemoData.id(kind, number).then do |id|
        User.find_by(id:) || User.create!(id:, password: Devise.friendly_token(32), **name_for(kind, number, female))
      end
    end

    # Owners, dentists and patients draw from the same lists at different steps,
    # so no two dentists share a whole name.
    def name_for(kind, number, female)
      shift = { owner: 7, dentist: 0, patient: 3 }.fetch(kind)
      names = female ? Roster::FEMALE_NAMES : Roster::MALE_NAMES
      index = (number - 1) / 2
      surname = Roster::SURNAMES[(index + shift + (index / 10)) % Roster::SURNAMES.size]
      { first_name: names[(index + shift) % names.size], last_name: surname[female ? 0 : 1] }
    end

    def clinic(spec, number)
      id = DemoData.id(:clinic, number)
      ::Clinic.find_by(id:) || create_clinic(id, spec, number)
    end

    def create_clinic(id, spec, number)
      clinic = ::Clinic.create!(
        id:, name: "#{spec.name} (демо)", city: 'Алматы', district: "#{spec.district} район", address: spec.address,
        latitude: spec.latitude, longitude: spec.longitude, **clinic_contacts(number),
        description: 'Выдуманная клиника для тестовой версии сайта. Такой клиники не существует.',
        status: :approved, submitted_at: now - 30.days, reviewed_at: now - 29.days
      )
      add_owner(clinic, number)
      add_branches(clinic, number)
      add_hours(clinic, spec)
      add_prices(clinic, spec)
      clinic
    end

    # Area code 000 is assigned to nobody and .invalid never resolves.
    def clinic_contacts(number)
      {
        phone: format('+7000100%04d', number), email: "clinic-#{number}@demo.invalid",
        whatsapp: ((format('+7000200%04d', number)) if (number % 3).zero?)
      }
    end

    def add_owner(clinic, number)
      owner = user(:owner, number, female: number.odd?)
      clinic.clinic_admins.create!(user: owner, status: :active, role: :owner, invited_by: owner,
                                   invited_at: now, accepted_at: now)
    end

    def add_branches(clinic, number)
      names = number % 6 == 2 ? ['Главный филиал', 'Второй филиал'] : ['Главный филиал']
      names.each_with_index do |name, index|
        clinic.clinic_branches.create!(name:, city: clinic.city, phone: clinic.phone,
                                       address: index.zero? ? clinic.address : 'ул. Запасная, 2')
      end
    end

    def add_hours(clinic, spec)
      Roster::HOURS.fetch(spec.hours).each do |weekday, (opens_at, closes_at)|
        clinic.opening_hours.create!(weekday:, opens_at:, closes_at:)
      end
    end

    def add_prices(clinic, spec)
      base = { 'Лечение кариеса' => 12_000, 'Лечение пульпита' => 24_000, 'Установка импланта' => 190_000 }
      base.each do |name, price|
        variants = Service.find_by!(name:).service_variants.order(:position).to_a
        # The catalogue lists implant brands from the dearest to the cheapest.
        variants.reverse! if name == 'Установка импланта'
        variants.each_with_index do |variant, step|
          from = (price * spec.price_level * (1 + (step * 0.25))).round(-3)
          clinic.clinic_services.create!(service: variant.service, service_variant: variant,
                                         price_from: from, price_to: (from * 1.4).round(-3))
        end
      end
    end

    def dentist(number, clinics)
      id = DemoData.id(:dentist, number)
      return if DentistProfile.exists?(id:)

      profile = create_profile(id, number)
      home = (number - 1) % clinics.size
      # Every sixth dentist also works somewhere else, on the other days.
      if (number % 6).zero?
        join(profile, clinics[home], number, days: [1, 3, 5])
        join(profile, clinics[(home + 5) % clinics.size], number, days: [2, 4, 6])
      else
        join(profile, clinics[home], number, days: number.even? ? [1, 2, 3, 4, 5] : [1, 2, 4, 5, 6])
      end
    end

    def create_profile(id, number)
      specializations = specializations_for(number)
      profile = DentistProfile.create!(
        id:, user: user(:dentist, number, female: number.odd?), status: :approved,
        years_of_experience: 2 + ((number * 7) % 23), bio: Roster::BIOS.fetch(specializations.first.name),
        education: "Демонстрационный медицинский университет, #{2000 + (number % 20)}",
        languages: [%w[ru kk], %w[ru], %w[kk ru en]][number % 3],
        accepts_children: specializations.first.name == 'Детский стоматолог' || (number % 4).zero?,
        submitted_at: now - 20.days, reviewed_at: now - 19.days,
        documents_verified_at: ((now - 19.days) if (number % 3) != 0)
      )
      profile.specializations = specializations
      profile
    end

    def specializations_for(number)
      names = CatalogueSeeds::SPECIALIZATIONS.pluck(:name)
      chosen = [names[(number - 1) % names.size]]
      chosen << names[(number + 3) % names.size] if (number % 5).zero?
      chosen.uniq.map { |name| Specialization.find_by!(name:) }
    end

    def join(profile, clinic, number, days:)
      membership = ClinicMembership.create!(
        clinic:, dentist_profile: profile, clinic_branch: clinic.clinic_branches.order(:created_at).first,
        status: :active, confirmed_by_clinic_at: now, confirmed_by_dentist_at: now,
        consultation_price: (5_000 + ((number % 8) * 1_000) unless (number % 9).zero?)
      )
      # Inside every pattern of opening hours, Saturday's short day included.
      shift = [%w[10:00 14:00], %w[10:00 16:00], %w[12:00 16:00]][number % 3]
      days.each do |weekday|
        weekday_end = weekday == 6 ? shift.last : format('%02d:00', shift.last.to_i + 2)
        membership.work_schedules.create!(weekday:, starts_at: shift.first, ends_at: weekday_end)
      end
    end

    def patient(number)
      user(:patient, number, female: number.odd?)
    end

    # Drawn teeth, not photos of anybody (demo_data/photos).
    def cases
      total = Roster::APPROVED_CASES + Roster::PENDING_CASES
      (1..total).each { |number| clinical_case(number) }
    end

    def clinical_case(number)
      id = DemoData.id(:case, number)
      return if DentistCase.exists?(id:)

      title, service_name, view, visits = Roster::CASES[(number - 1) % Roster::CASES.size]
      record = DentistCase.new(case_attributes(number).merge(id:, title:, visits_count: visits,
                                                             service: Service.find_by!(name: service_name)))
      %w[before after].each { |stage| record.photos.build(stage:, view:, image: drawing(view, stage)) }
      record.save!(context: :submission)
    end

    def case_attributes(number)
      pending = number > Roster::APPROVED_CASES
      {
        # The first few dentists get two each, so a profile has a portfolio.
        dentist_profile_id: DemoData.id(:dentist, ((number - 1) % 10) + 1),
        status: pending ? :pending : :approved, reviewed_at: (now - 5.days unless pending),
        description: 'Выдуманный пример работы для тестовой версии. Вместо фотографий пациента — рисунки.',
        consent_confirmed_at: now, completed_at: now - (number * 9).days
      }
    end

    def drawing(view, stage)
      path = File.join(__dir__, 'photos', "#{view}-#{stage}.jpg")
      ActionDispatch::Http::UploadedFile.new(tempfile: File.open(path), filename: "#{view}-#{stage}.jpg",
                                             type: 'image/jpeg')
    end
  end
end
