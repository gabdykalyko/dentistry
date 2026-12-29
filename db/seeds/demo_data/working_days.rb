# frozen_string_literal: true

module DemoData
  # Full working days for the clinic's calendar: visits of different lengths, a
  # break, «занято», somebody who did not come and a request still waiting. For
  # three clinics, so that some doctors are also busy somewhere else, on the last
  # working day, today and the two weeks after it. A later run starts the days
  # over from the day it runs on.
  #
  # Like Bookings, rows are inserted without validations and callbacks: nobody
  # may be messaged and the past cannot pass «ahead of now».
  class WorkingDays
    CLINICS = [1, 2, 5].freeze
    DAYS_AHEAD = 14
    # Requests wait only on the nearest days: a clinic that leaves two weeks of
    # them unanswered is not the one to show.
    REQUESTS_AHEAD = 2

    # A doctor's day in half hours from its start: what, for how many of them.
    # Every other doctor of a clinic gets the next line.
    PATTERNS = [
      [[:visit, 2], [:free, 1], [:visit, 1], [:break, 2], [:visit, 3], [:free, 1], [:request, 1], [:visit, 2]],
      [[:no_show, 1], [:free, 1], [:visit, 2], [:free, 1], [:visit, 2], [:busy, 1], [:free, 1], [:visit, 1], [:visit, 4]],
      [[:visit, 4], [:free, 1], [:visit, 1], [:free, 1], [:visit, 1], [:visit, 2], [:request, 1], [:free, 2], [:visit, 1]],
      [[:visit, 1], [:visit, 2], [:free, 2], [:visit, 1], [:break, 1], [:visit, 2], [:free, 1], [:visit, 2]]
    ].freeze

    # Minutes by procedure name; the others keep half an hour.
    LENGTHS = {
      'Лечение пульпита' => 90, 'Перелечивание каналов' => 120, 'Лечение периодонтита' => 90, 'Лечение кариеса' => 60,
      'Реставрация зуба' => 60, 'Виниры' => 120, 'Коронка на зуб' => 60, 'Удаление зуба' => 60, 'Удаление зуба мудрости' => 90,
      'Установка импланта' => 90, 'Профессиональная чистка зубов' => 60, 'Брекеты' => 90
    }.freeze

    def initialize(now: Time.current)
      @now = now
      # Who has already been seen on a clinic's day, so nobody is there twice.
      @people = Hash.new(0)
    end

    def call
      clear
      CLINICS.each { |number| clinic(::Clinic.find(DemoData.id(:clinic, number)), DemoData.id(:owner, number)) }
    end

    private

    attr_reader :now

    # Only what this class made: entered by a demo owner, or a demo patient's
    # request at these clinics that is not one of Bookings'.
    def clear
      clinics = CLINICS.map { |number| DemoData.id(:clinic, number) }
      Appointment.where(entered_by_id: DemoData.ids(:owner)).delete_all
      Appointment.where(clinic_id: clinics, patient_id: DemoData.ids(:patient)).where.not(id: DemoData.ids(:appointment)).delete_all
      BusyTime.where(clinic_id: clinics).delete_all
    end

    def clinic(clinic, owner_id)
      memberships = clinic.clinic_memberships.active.where(dentist_profile_id: DemoData.ids(:dentist))
                          .includes(:work_schedules, dentist_profile: :services)
                          .sort_by { |membership| DemoData.ids(:dentist).index(membership.dentist_profile_id) }
      memberships.each_with_index do |membership, index|
        lengths(membership)
        days(membership).each { |date| day(membership, date, PATTERNS[index % PATTERNS.size], owner_id) }
      end
    end

    def lengths(membership)
      membership.dentist_profile.services.each do |service|
        minutes = LENGTHS[service.name] or next
        VisitLength.create_with(minutes:).find_or_create_by!(clinic_membership: membership, service:)
      end
    end

    # The last day they worked, so that a finished day is there to see too, and
    # the coming two weeks.
    def days(membership)
      works = ->(date) { membership.work_schedules.any? { |row| row.weekday == date.wday } }
      today = now.to_date
      [(1..7).map { |ago| today - ago }.find(&works), *(0..DAYS_AHEAD).map { |ahead| today + ahead }.select(&works)].compact
    end

    def day(membership, date, pattern, owner_id)
      hours = membership.work_schedules.find { |row| row.weekday == date.wday }
      at = date.in_time_zone.change(hour: hours.starts_at.hour)
      closing = date.in_time_zone.change(hour: hours.ends_at.hour)

      pattern.each_with_index do |(kind, halves), index|
        ends = at + (halves * 30).minutes
        break if ends > closing

        kind = :free if kind == :request && date > now.to_date + REQUESTS_AHEAD
        put(kind, membership, at, ends, owner_id, index) unless kind == :free || taken?(membership, at, ends)
        at = ends
      end
    end

    # At their other clinic, or by one of Bookings' from an earlier run.
    def taken?(membership, from, to)
      [Appointment.taking_time, BusyTime.all].any? do |scope|
        scope.where(dentist_profile_id: membership.dentist_profile_id).overlapping(from, to).exists?
      end
    end

    # rubocop:disable Rails/SkipsModelValidations
    def put(kind, membership, from, to, owner_id, index)
      if kind.in?(%i[break busy])
        return BusyTime.insert!({ dentist_profile_id: membership.dentist_profile_id, clinic_id: membership.clinic_id, kind: kind.to_s,
                                  starts_at: from, ends_at: to, created_at: now, updated_at: now })
      end

      Appointment.insert!(visit(kind, membership, from, to, owner_id, index))
    end
    # rubocop:enable Rails/SkipsModelValidations

    def visit(kind, membership, from, to, owner_id, index)
      number = person(membership.clinic_id, from.to_date)
      status = status_of(kind, from, to)
      minutes = ((to - from) / 60).to_i
      { dentist_profile_id: membership.dentist_profile_id, clinic_id: membership.clinic_id, clinic_branch_id: membership.clinic_branch_id,
        requested_at: from, duration_minutes: minutes, status:, service_id: service(membership, minutes, index)&.id,
        scheduled_at: (from unless status == 'pending'), responded_at: (now - 1.day unless status == 'pending'), reminded_at: now,
        created_at: [from, now].min - 2.days, updated_at: now,
        # A request comes from the site, so from an account; the rest called.
        patient_id: nil, guest_name: nil, guest_phone: nil, entered_by_id: nil }
        .merge(kind == :request ? { patient_id: DemoData.id(:patient, number + 1) } : caller(number, owner_id))
    end

    def person(clinic_id, date)
      ((date.yday * 7) + (@people[[clinic_id, date]] += 1)) % Roster::PATIENTS
    end

    def status_of(kind, from, to)
      return from > now ? 'confirmed' : 'no_show' if kind == :no_show
      return 'completed' if to <= now

      kind == :request && from > now ? 'pending' : 'confirmed'
    end

    # The +7 000 range is assigned to nobody. The same number is the same person,
    # so typing it again finds them.
    def caller(number, owner_id)
      female = number.even?
      name = (female ? Roster::FEMALE_NAMES : Roster::MALE_NAMES)[number % 20]
      surname = Roster::SURNAMES[(number + 5) % Roster::SURNAMES.size][female ? 0 : 1]
      { guest_name: "#{name} #{surname}", guest_phone: format('+7000300%04d', number + 1), entered_by_id: owner_id }
    end

    def service(membership, minutes, index)
      fitting = membership.dentist_profile.services.select { |service| LENGTHS.fetch(service.name, 30) == minutes }.sort_by(&:name)
      fitting[index % fitting.size] if fitting.any?
    end
  end
end
