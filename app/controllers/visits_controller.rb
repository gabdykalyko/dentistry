# frozen_string_literal: true

# A guest has no account, so until now they could book a visit and then had no
# way to call it off. They prove the phone again with a one-time code and get
# their upcoming visits, which is the same proof the booking itself required.
class VisitsController < ApplicationController
  # How long proving the phone keeps the list open.
  SESSION_TTL = 30.minutes

  before_action :expire_stale_verification

  def show
    @phone = verified_phone
    @visits = @phone ? upcoming_visits(@phone) : Appointment.none

    @page = PageMetadata.build(
      heading: t('visits.heading'),
      description: t('visits.description'),
      canonical: canonical_url,
      noindex: true
    )
  end

  # Sends the code.
  def create_code
    result = phone_verifier.issue(phone: params[:phone], request_ip: request.remote_ip)

    if result.success?
      session[:visits_phone_candidate] = User.normalize_phone_number(params[:phone])
      redirect_to visits_path, notice: t('visits.code_sent')
    else
      redirect_to visits_path, alert: verification_error_message(result.error_code)
    end
  end

  # Checks the code and opens the list.
  def create
    phone = session[:visits_phone_candidate].presence || User.normalize_phone_number(params[:phone])
    result = phone_verifier.verify(phone:, code: params[:code])

    unless result.success?
      redirect_to visits_path, alert: verification_error_message(result.error_code)
      return
    end

    phone_verifier.consume_verified(phone:)
    session[:visits_phone] = phone
    session[:visits_verified_at] = Time.current.iso8601
    session.delete(:visits_phone_candidate)

    redirect_to visits_path
  end

  def destroy
    phone = verified_phone
    return redirect_to visits_path, alert: t('visits.verify_phone_first') if phone.blank?

    visit = upcoming_visits(phone).find_by(id: params[:id])
    return redirect_to visits_path, alert: t('visits.not_found') if visit.nil?

    visit.update!(status: :cancelled, responded_at: Time.current)
    redirect_to visits_path, notice: t('visits.cancelled')
  end

  private

  def phone_verifier
    @phone_verifier ||= Auth::Services::PhoneVerifier.new
  end

  def verified_phone
    session[:visits_phone].presence
  end

  # Proving a phone does not keep the list open forever: a shared phone or a
  # borrowed browser should not expose someone's visits an hour later.
  def expire_stale_verification
    verified_at = session[:visits_verified_at]
    return if verified_at.blank?
    return if Time.zone.parse(verified_at) > SESSION_TTL.ago

    session.delete(:visits_phone)
    session.delete(:visits_verified_at)
  end

  # Only what the patient could still call off: their own future visits that
  # nobody has closed yet.
  #
  # Matched on the phone rather than on one column: booking creates a patient
  # account now, so a recent visit hangs off patient_id while anything booked
  # before that still sits in guest_phone. Both are the same person's.
  def upcoming_visits(phone)
    Appointment.for_phone(phone)
               .where(status: %i[pending confirmed])
               .where(requested_at: Time.current..)
               .includes(:clinic, dentist_profile: :user)
               .order(:requested_at)
  end

  def verification_error_message(code)
    t("visits.errors.#{code}", default: t('visits.errors.other'))
  end
end
