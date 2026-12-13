# frozen_string_literal: true

# A patient's upcoming visits, with the way to call one off. Behind the Telegram
# sign-in like the rest of the account: the page asks for it when nobody is
# signed in.
class VisitsController < ApplicationController
  def show
    @visits = current_user ? upcoming_visits : Appointment.none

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

    visit.update!(status: :cancelled, responded_at: Time.current)
    redirect_to visits_path, notice: t('visits.cancelled')
  end

  private

  # Only what the patient could still call off: their own future visits that
  # nobody has closed yet.
  def upcoming_visits
    current_user.appointments
                .where(status: %i[pending confirmed])
                .where(requested_at: Time.current..)
                .includes(:clinic, dentist_profile: :user)
                .order(:requested_at)
  end
end
