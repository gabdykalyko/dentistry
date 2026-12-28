# frozen_string_literal: true

module Account
  # «Мои клиники»: the clinics this person runs, registering one, and one
  # clinic's page (prices, team, the card patients see). The app's `clinics`,
  # `clinics/new` and `clinics/[id]` screens, through the same
  # Clinics::Services::ClinicCard.
  class ClinicsController < CabinetController
    # The app's codes for the same mistakes (CreateClinic, UpdateClinic).
    ERROR_CODES = Clinics::GQL::Clinics::CreateMutation::ERROR_CODES

    before_action :find_clinic, only: %i[show update]

    def index
      return signed_out(t('cabinet.items.clinics')) if current_user.nil?

      @clinics = managed_clinics.order(:name)
      @waiting = ClinicMembership.pending_clinic.where(clinic_id: @clinics.select(:id)).group(:clinic_id).count
      cabinet_page(t('cabinet.items.clinics'))
    end

    def show
      build_page
    end

    def new
      return signed_out(t('my_clinics.new_title')) if current_user.nil?

      @clinic = Clinic.new(city: t('my_clinics.default_city'))
      cabinet_page(t('my_clinics.new_title'))
    end

    def create
      return redirect_to new_account_clinic_path if current_user.nil?

      result = Clinics::Services::ClinicCard.new(current_user).create(card_params)
      return redirect_to account_clinic_path(id: result.clinic), notice: t('my_clinics.created'), status: :see_other if result.success?

      @clinic = result.clinic
      @problems = error_codes(result.errors)
      cabinet_page(t('my_clinics.new_title'))
      render :new, status: :unprocessable_content
    end

    def update
      result = Clinics::Services::ClinicCard.new(current_user).update(@clinic, card_params)
      return redirect_to account_clinic_path(id: @clinic), notice: t('cabinet.saved'), status: :see_other if result.success?

      @problems = result.error_code ? [result.error_code] : error_codes(result.errors)
      build_page
      render :show, status: :unprocessable_content
    end

    private

    def managed_clinics
      current_user.managed_clinics
    end

    def find_clinic
      return redirect_to account_clinics_path if current_user.nil?

      @clinic = managed_clinics.find_by(id: params[:id])
      redirect_to account_clinics_path, status: :see_other if @clinic.nil?
    end

    def card_params
      form = params.fetch(:clinic, {})
      Clinics::Services::ClinicCard::FIELDS.index_with { |field| form[field].to_s.strip }
                                           .merge(%i[description district].index_with { |field| form[field].to_s.strip.presence })
    end

    def error_codes(errors)
      errors.map { |error| ERROR_CODES.fetch([error.attribute, error.type]) { "FIELD:#{error.attribute}" } }.uniq
    end

    def build_page
      @prices = prices
      @services = Service.grouped(Service.includes(:service_variants)).flat_map(&:last)
      build_team
      @policy = ClinicPolicy.new(current_user, @clinic)
      @found = DentistProfile.to_invite(params[:dentist_q], except: @team.map(&:dentist_profile_id))
      @admins = @clinic.clinic_admins.active.includes(:user, :invited_by).in_order_of(:role, %w[owner admin]).order(:accepted_at)
      @invitations = @clinic.clinic_admin_invitations.open.includes(:created_by).order(created_at: :desc)
      cabinet_page(@clinic.name)
    end

    # The doctors, and what they do: a price nobody does gets a note.
    def build_team
      @team = @clinic.clinic_memberships.includes(:work_schedules, dentist_profile: %i[user services])
                     .where.not(status: :rejected).order(:created_at)
      @done = @team.select(&:active?).flat_map { |membership| membership.dentist_profile.service_ids }.to_set
    end

    def prices
      @clinic.clinic_services.includes(:service, :service_variant).order('services.position', 'services.name')
             .order('service_variants.position').references(:services, :service_variants)
    end

    def signed_out(heading)
      cabinet_page(heading)
      render 'cabinet/signed_out', locals: { heading: }
    end
  end
end
