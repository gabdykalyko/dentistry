# frozen_string_literal: true

module Account
  # «Заявки»: the requests a dentist and the clinics they manage receive, and
  # the answer to one. The app's inbox tab and `request/[id]`. Open pages
  # refresh themselves when a request comes in or changes (Appointment
  # broadcasts a Turbo refresh to the dentist's and the clinic's stream).
  class InboxController < CabinetController
    # Pending first: those wait on this person. Then by time, soonest first.
    ORDER = %w[pending confirmed completed no_show rejected cancelled].freeze
    LIMIT = 100

    before_action :require_professional

    def index
      requests = Appointment.incoming_for(current_user).includes(:clinic, :patient, dentist_profile: :user)
                            .recent_first.limit(LIMIT).to_a
      @dentists = requests.map(&:dentist_profile).uniq.sort_by { |dentist| dentist.user.full_name }
      @dentist_id = params[:dentist].presence
      requests.select! { |request| request.dentist_profile_id == @dentist_id } if @dentist_id
      @requests = requests.sort_by { |request| [ORDER.index(request.status), request.requested_at] }
      cabinet_page(t('cabinet.items.inbox'))
    end

    def show
      @request = find_request
      return redirect_to account_inbox_path, alert: t('visits.not_found') if @request.nil?

      cabinet_page(helpers.visit_patient_name(@request) || t('inbox.patient'))
    end

    def update
      request = find_request
      return redirect_to account_inbox_path, alert: t('visits.not_found') if request.nil?

      result = Appointments::Services::StatusChange.new(user: current_user, appointment: request,
                                                        status: params[:status], source: 'web').call
      message = result.success? ? { notice: t("inbox.done.#{params[:status]}") } : { alert: failure_text(result) }
      redirect_back_or_to account_request_path(id: request), status: :see_other, **message
    end

    private

    # The usual reason: a colleague, or the patient, answered first.
    def failure_text(result)
      taken = result.error_code == Appointments::Services::StatusChange::INVALID_TRANSITION
      t(taken ? 'inbox.already_handled' : 'inbox.update_failed')
    end

    def find_request
      Appointment.incoming_for(current_user).includes(:clinic, :patient, dentist_profile: :user).find_by(id: params[:id])
    end

    def require_professional
      return redirect_to account_path if current_user.nil?

      redirect_to account_path unless current_user.professional?
    end

    # The streams this person's inbox listens to: their own as a dentist and
    # each clinic's they manage.
    helper_method def inbox_streams
      streams = current_user.managed_clinics.map { |clinic| [clinic, :requests] }
      streams << [current_user.dentist_profile, :requests] if current_user.dentist_profile
      streams
    end
  end
end
