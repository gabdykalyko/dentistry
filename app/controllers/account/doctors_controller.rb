# frozen_string_literal: true

module Account
  # «Профиль врача»: create it («Я врач»), or change what patients read (years,
  # about, specialisations); where moderation stands; the clinics that invite
  # this doctor, to answer. The app's `doctor` screen, through the same
  # Dentists::Services::ProfileUpsert.
  class DoctorsController < CabinetController
    before_action :require_user, except: :show

    # The app's codes for the same mistakes (UpsertDentistProfile).
    ERROR_CODES = Dentists::GQL::DentistProfiles::UpsertMutation::ERROR_CODES

    # Signed out (from «Врачам и клиникам»): the way in on the page itself,
    # and signing in reloads it, so the doctor lands on the form.
    def show
      return render_signed_out if current_user.nil?

      build_page
    end

    def update
      new_profile = current_user.dentist_profile.nil?
      result = Dentists::Services::ProfileUpsert.new(current_user).call(**profile_params)
      if result.success?
        # A new doctor's next step: check what is ticked for them.
        redirect_to new_profile ? account_procedures_path : account_doctor_path, notice: t('cabinet.saved'), status: :see_other
      else
        @problems = result.error_code ? [result.error_code] : error_codes(result.errors)
        build_page
        render :show, status: :unprocessable_content
      end
    end

    private

    def profile_params
      form = params.fetch(:dentist_profile, {})
      { bio: form[:bio].to_s.strip.presence, years_of_experience: form[:years_of_experience].presence&.to_i,
        specialization_ids: Array(form[:specialization_ids]) }
    end

    def error_codes(errors)
      errors.map { |error| ERROR_CODES.fetch([error.attribute, error.type]) { "FIELD:#{error.attribute}" } }.uniq
    end

    def build_page
      @dentist = current_user.dentist_profile
      @specializations = Specialization.order(:name)
      @memberships = @dentist ? @dentist.clinic_memberships.includes(:clinic).where.not(status: :rejected).order(:created_at) : []
      @form = form_values
      cabinet_page(t('cabinet.items.doctor'))
    end

    # What the form shows: what was sent when it comes back with a mistake,
    # else what is saved.
    def form_values
      sent = params[:dentist_profile]
      return { years: sent[:years_of_experience], bio: sent[:bio], ids: Array(sent[:specialization_ids]) } if sent

      { years: @dentist&.years_of_experience, bio: @dentist&.bio, ids: @dentist ? @dentist.specialization_ids : [] }
    end

    def render_signed_out
      cabinet_page(t('cabinet.items.doctor'))
      render 'cabinet/signed_out', locals: { heading: t('cabinet.items.doctor') }
    end

    def require_user
      redirect_to account_path if current_user.nil?
    end
  end
end
