# frozen_string_literal: true

# One card's strip of free times, from a given day: what the arrows and the
# date picker on a listing card fetch (shared/lib/slot-strip.ts) to page
# through the month without leaving the list. The same partial the list
# renders, so a paged strip looks and books exactly like the first one.
class SlotsController < ApplicationController
  # How many days one strip shows; the arrows move by this much.
  WINDOW = 4

  def show
    membership = ClinicMembership.listed
                                 .joins(:dentist_profile, :clinic)
                                 .merge(DentistProfile.approved)
                                 .where(clinics: { status: :approved })
                                 .includes(:work_schedules, { clinic: :opening_hours }, dentist_profile: :user)
                                 .find(params.expect(:membership_id))
    service = Service.by_slug(params[:service]).first if params[:service].present?
    board = Appointments::Services::SlotBoard.new(membership, days: WINDOW, from: window_start, service:)

    render partial: 'shared/slot_strip', locals: { membership:, board:, service: }
  end

  private

  # Any day from today to the last one a booking can reach, so that the last
  # window still ends inside the horizon.
  def window_start
    last = Date.current + Appointments::Services::SlotFinder::HORIZON_DAYS - WINDOW + 1
    Date.parse(params[:from].to_s).clamp(Date.current, last)
  rescue Date::Error
    Date.current
  end
end
