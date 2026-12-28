# frozen_string_literal: true

# A patient's visits: the coming ones, with the way to call one off, and the
# ones already answered or past, each with where its request stands (sent →
# confirmed → completed, or cancelled). Behind the Telegram sign-in like the
# rest of the account: the page asks for it when nobody is signed in.
class VisitsController < CabinetController
  HISTORY_LIMIT = 20

  def show
    @visits = current_user ? upcoming_visits : Appointment.none
    @history = current_user ? past_visits : Appointment.none

    @page = PageMetadata.build(
      heading: t('visits.heading'),
      description: t('visits.description'),
      canonical: canonical_url,
      noindex: true
    )
  end

  def destroy
    return redirect_to visits_path, alert: t('visits.sign_in_first') if current_user.nil?

    visit = upcoming_visits.find_by(id: params[:id])
    return redirect_to visits_path, alert: t('visits.not_found') if visit.nil?

    result = Appointments::Services::StatusChange.new(user: current_user, appointment: visit, status: 'cancelled',
                                                      source: 'web').call
    return redirect_to visits_path, alert: t('visits.cancel_failed'), status: :see_other unless result.success?

    respond_to do |format|
      # The card goes, the page stays where it was scrolled.
      format.turbo_stream { render turbo_stream: cancel_streams(visit) }
      format.html { redirect_to visits_path, notice: t('visits.cancelled') }
    end
  end

  private

  def cancel_streams(visit)
    streams = [turbo_stream.remove(visit),
               turbo_stream.replace('cabinet_flash', partial: 'cabinet/flash', locals: { notice: t('visits.cancelled'), alert: nil })]
    streams << turbo_stream.replace('visits_empty', partial: 'visits/empty', locals: { hidden: false }) if upcoming_visits.none?
    streams
  end

  # Only what the patient could still call off: their own future visits that
  # nobody has closed yet.
  def upcoming_visits
    current_user.appointments
                .where(status: %i[pending confirmed])
                .where(requested_at: Time.current..)
                .includes(:clinic, dentist_profile: [:user, { photo_attachment: :blob }])
                .order(:requested_at)
  end

  # Everything else, newest first: closed requests and visits whose time has
  # passed. A completed one without a review offers to leave it.
  def past_visits
    current_user.appointments
                .where.not(id: upcoming_visits.select(:id))
                .includes(:clinic, :review, dentist_profile: [:user, { photo_attachment: :blob }])
                .recent_first
                .limit(HISTORY_LIMIT)
  end
end
