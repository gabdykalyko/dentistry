# frozen_string_literal: true

module DemoData
  # The clinical cases: one before/after pair each, shown by a dentist whose
  # speciality does that work; the last ones wait for a moderator. An earlier
  # fill's cases are rewritten in place (same ids), and ones no longer on the
  # list go.
  class Portfolio
    def initialize(now: Time.current)
      @now = now
    end

    def call
      Roster::CASES.each.with_index(1) { |spec, number| clinical_case(spec, number) }
      surplus = DemoData.ids(:case).drop(Roster::CASES.size)
      DentistCase.where(id: surplus).find_each(&:destroy!)
    end

    private

    attr_reader :now

    def clinical_case(spec, number)
      id = DemoData.id(:case, number)
      record = DentistCase.find_by(id:) || DentistCase.new(id:, status: :approved)
      paths = %w[before after].map { |stage| Images.path('cases', "#{spec.pair}-#{stage}.jpg") }
      return if up_to_date?(record, spec, paths)

      write(record, spec, number, paths)
      # Set past the callbacks: a case that arrives "pending" would message the
      # real moderators (ModerationNotices).
      settle(record, number)
    end

    def up_to_date?(record, spec, paths)
      record.persisted? && record.title == spec.title &&
        record.dentist_profile_id == DemoData.id(:dentist, spec.dentist) &&
        record.photos.map { |photo| photo.image.blob.filename.to_s }.sort == paths.map { |path| Images.name(path) }.sort
    end

    def write(record, spec, number, paths)
      record.photos.destroy_all
      record.assign_attributes(attributes(spec, number))
      photos = %w[before after].zip(paths).map do |stage, path|
        [record.photos.build(stage:, view: :front, image: Images.upload(path)), path]
      end
      record.save!(context: :submission)
      photos.each { |photo, path| Images.label(photo.image, path) }
    end

    def attributes(spec, number)
      {
        dentist_profile_id: DemoData.id(:dentist, spec.dentist), title: spec.title, visits_count: spec.visits,
        service: Service.find_by!(slug: spec.service),
        description: 'Пример работы для тестовой версии. Изображения сгенерированы нейросетью: такого пациента не было.',
        consent_confirmed_at: now, completed_at: now - (number * 9).days
      }
    end

    def settle(record, number)
      pending = number > Roster::CASES.size - Roster::PENDING_CASES
      DentistCase.where(id: record.id).update_all(status: pending ? 'pending' : 'approved', # rubocop:disable Rails/SkipsModelValidations
                                                  reviewed_at: (now - 5.days unless pending))
    end
  end
end
