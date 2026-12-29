# frozen_string_literal: true

module DemoData
  # Requests in every status, and reviews behind completed visits.
  #
  # Appointments are inserted without validations and callbacks: a past visit
  # cannot pass "the time is free and ahead", and no demo row may set off a
  # notification job.
  class Bookings
    COUNTS = { completed: 60, pending: 12, confirmed: 12, rejected: 6, cancelled: 6, no_show: 4 }.freeze
    PAST = %i[completed no_show].freeze
    # Completed visits that got a review; every fourth one is of the clinic.
    REVIEWED = 45

    def initialize(now: Time.current)
      @now = now
      @memberships = ClinicMembership.active.where(dentist_profile_id: DemoData.ids(:dentist))
                                     .includes(:work_schedules, :clinic, :dentist_profile)
                                     .sort_by { |m| [DemoData.ids(:dentist).index(m.dentist_profile_id), m.clinic.name] }
    end

    def call
      return if memberships.empty?

      COUNTS.flat_map { |status, count| [status] * count }.each.with_index(1) do |status, number|
        appointment = Appointment.find_by(id: DemoData.id(:appointment, number))
        appointment ? move_forward(appointment) : book(number, status)
      end
      reviews
    end

    private

    attr_reader :now, :memberships

    def book(number, status)
      membership = memberships[(number * 7) % memberships.size]
      time = PAST.include?(status) ? past_time(membership, number) : free_time(membership, number)
      return if time.nil?

      Appointment.insert!(row(number, status, membership, time)) # rubocop:disable Rails/SkipsModelValidations
    end

    def row(number, status, membership, time)
      asked_at = [time - 3.days, now - ((number % 30) + 1).hours].min
      {
        id: DemoData.id(:appointment, number), status: status.to_s, requested_at: time,
        patient_id: DemoData.id(:patient, ((number - 1) % Roster::PATIENTS) + 1),
        dentist_profile_id: membership.dentist_profile_id, clinic_id: membership.clinic_id,
        clinic_branch_id: membership.clinic_branch_id, created_at: asked_at, updated_at: asked_at,
        scheduled_at: (time if %i[confirmed completed no_show].include?(status)),
        responded_at: (asked_at + 1.hour unless status == :pending),
        # So the reminder job never picks a demo visit up.
        reminded_at: (now if status == :confirmed)
      }
    end

    # One of the free times in the coming days, not always the very first.
    def free_time(membership, number)
      finder = Appointments::Services::SlotFinder.new(membership)
      date = finder.dates_with_slots(limit: 6).drop(1 + (number % 3)).first
      slots = date ? finder.slots_on(date) : []
      slots[number % slots.size] if slots.any?
    end

    def past_time(membership, number)
      date = now.to_date - (3 + ((number * 5) % 80))
      date -= 1 until (schedule = membership.work_schedules.find { |s| s.weekday == date.wday })
      times = Appointments::Services::SlotFinder.times_within(date, schedule)
      times[number % times.size]
    end

    # A second run, days later: what was still ahead is ahead again.
    def move_forward(appointment)
      return unless (appointment.pending? || appointment.confirmed?) && appointment.requested_at <= now

      membership = memberships.find do |m|
        m.dentist_profile_id == appointment.dentist_profile_id && m.clinic_id == appointment.clinic_id
      end
      time = membership && free_time(membership, appointment.requested_at.day)
      return unless time

      appointment.update_columns(requested_at: time, scheduled_at: (time if appointment.confirmed?), updated_at: now) # rubocop:disable Rails/SkipsModelValidations
    end

    def reviews
      (1..REVIEWED).each do |number|
        appointment = Appointment.completed.find_by(id: DemoData.id(:appointment, number))
        next if appointment.nil? || appointment.review

        review(appointment, number)
      end
    end

    def review(appointment, number)
      rating, body, tags = Roster::REVIEWS[number % Roster::REVIEWS.size]
      at = appointment.requested_at + 1.day
      Review.create!(appointment:, author: appointment.patient, rating:, body:, tags:, created_at: at,
                     reviewable: (number % 4).zero? ? appointment.clinic : appointment.dentist_profile)
    end
  end
end
