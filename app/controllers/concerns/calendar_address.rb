# frozen_string_literal: true

# Where a calendar page stands and where its links lead: the day, the view, and
# the addresses of whichever calendar it is, a clinic's (@clinic) or a doctor's
# own.
module CalendarAddress
  extend ActiveSupport::Concern

  # How far a date in the address may be: a typo must not build the year 9999.
  REACH = 1.year

  included do
    helper_method :week?, :date, :entry_allowed?, :calendar_streams, :calendar_path_with, :calendar_busy_times_path,
                  :calendar_busy_path, :calendar_move_path
  end

  private

  def week? = params[:view] == 'week'

  def date
    @date ||= begin
      asked = params[:date].presence || params[:at] || params[:starts_on]
      Date.iso8601(asked.to_s.first(10)).clamp(Date.current - REACH, Date.current + REACH)
    rescue Date::Error
      Date.current
    end
  end

  def dates = week? ? date.all_week.to_a : [date]

  # This calendar with something changed: another day, doctor, view or panel.
  def calendar_path_with(**changes)
    query = { date: params[:date] && date.iso8601, view: params[:view].presence,
              dentist: params[:dentist].presence }.merge(changes).compact
    @clinic ? account_clinic_calendar_path(clinic_id: @clinic, **query) : account_my_day_path(**query)
  end

  def calendar_busy_times_path
    @clinic ? account_clinic_busy_times_path(clinic_id: @clinic) : account_my_busy_times_path
  end

  def calendar_busy_path(busy)
    @clinic ? account_clinic_busy_time_path(clinic_id: @clinic, id: busy) : account_my_busy_time_path(id: busy)
  end

  def calendar_move_path(visit)
    @clinic ? account_clinic_visit_move_path(clinic_id: @clinic, visit:) : account_my_visit_move_path(visit:)
  end

  # Patients are written in by the clinic, never from a doctor's own day.
  def entry_allowed?
    @clinic.present? && Appointments::Services::PatientEntry.allowed?(@clinic)
  end

  # A refresh says only that something changed; each page asks again for
  # itself. A doctor's stream covers their visits at other clinics too.
  def calendar_streams
    dentists = @calendar.everyone.map { |dentist| [dentist, :requests] }
    @clinic ? [[@clinic, :requests], *dentists] : dentists
  end
end
