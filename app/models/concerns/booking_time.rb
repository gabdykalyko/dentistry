# frozen_string_literal: true

# Which times a new request may ask for. The model checks it too, because a
# time can arrive from a stale page or straight from the API.
module BookingTime
  extend ActiveSupport::Concern

  # What is offered without a published schedule (BookingForm): the half hours
  # from 09:00 to 20:00. In minutes since midnight.
  FREE_FORM_MINUTES = (9 * 60)..(20 * 60)

  included do
    validate :requested_at_is_plausible, on: :create, if: :pending?
    # The clinic writing somebody in may go outside the hours (PatientEntry).
    validate :requested_at_is_available, on: :create, unless: :entered_by_id?
  end

  private

  # The past and the far future are nobody's visit, schedule or not.
  def requested_at_is_plausible
    return if requested_at.blank?
    return if requested_at > Time.current && requested_at.to_date <= Date.current + ::Appointments::Services::SlotFinder::HORIZON_DAYS

    errors.add(:requested_at, :invalid)
  end

  # A dentist is booked into their hours here, or the clinic's
  # (ClinicMembership#bookable_hours). With neither known a
  # request takes a wished-for time, so clinics we have not onboarded properly
  # do not become unbookable.
  def requested_at_is_available
    return if errors.include?(:requested_at) || dentist_profile_id.blank? || clinic_id.blank? || requested_at.blank?

    membership = dentist_profile.clinic_memberships.active.find_by(clinic_id:)
    errors.add(:requested_at, :invalid) if membership && !open_time?(membership)
  end

  def open_time?(membership)
    finder = ::Appointments::Services::SlotFinder.new(membership, minutes: duration_minutes)
    return finder.available?(requested_at) if finder.schedule?

    !pending? || free_form_time?
  end

  def free_form_time?
    at = requested_at.in_time_zone
    FREE_FORM_MINUTES.cover?((at.hour * 60) + at.min) && (at.min % 30).zero? &&
      DayOff.where(dentist_profile_id:).at_clinic(clinic_id).upcoming.none? { |day_off| day_off.dates.cover?(at.to_date) } && !dentist_busy?
  end

  def dentist_busy?
    finder = ::Appointments::Services::SlotFinder
    day = requested_at.to_date
    finder.busy?(finder.taken(dentist_profile_id, from: day, to: day)[dentist_profile_id], requested_at, duration_minutes)
  end
end
