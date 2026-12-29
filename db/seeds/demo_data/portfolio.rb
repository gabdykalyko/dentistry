# frozen_string_literal: true

module DemoData
  # The clinical cases: the article pairs of Roster::CASES. An earlier fill's
  # cases are rewritten in place (same ids), and ones no longer on the list go.
  # They are created approved: a pending one would message the real moderators
  # (ModerationNotices).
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

      write(record, spec, paths)
    end

    def up_to_date?(record, spec, paths)
      record.persisted? && record.approved? && record.title == spec.title && record.source_credit == spec.credit &&
        record.dentist_profile_id == DemoData.id(:dentist, spec.dentist) &&
        record.photos.map { |photo| photo.image.blob.filename.to_s }.sort == paths.map { |path| Images.name(path) }.sort
    end

    def write(record, spec, paths)
      # An earlier fill's case is replaced whole, so nothing of the old one
      # (visits, date, review) stays under the new pictures, and no
      # "decided" message goes out for a status that changes.
      record = replace(record) if record.persisted?
      record.assign_attributes(attributes(spec))
      photos = %w[before after].zip(paths).map do |stage, path|
        [record.photos.build(stage:, view: :front, image: Images.upload(path)), path]
      end
      record.save!(context: :submission)
      photos.each { |photo, path| Images.label(photo.image, path) }
    end

    def replace(record)
      record.destroy!
      DentistCase.new(id: record.id, status: :approved)
    end

    def attributes(spec)
      {
        dentist_profile_id: DemoData.id(:dentist, spec.dentist), title: spec.title, source_credit: spec.credit,
        service: Service.find_by!(slug: spec.service), description: 'Пример оформления работы для тестовой версии сайта.',
        consent_confirmed_at: now, reviewed_at: now
      }
    end
  end
end
