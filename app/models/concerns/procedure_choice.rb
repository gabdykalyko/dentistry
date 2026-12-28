# frozen_string_literal: true

# The procedures a dentist does. The dentist says which; until they have
# (procedures_confirmed_at), the list is the suggestion for their specialities
# (Service::SUGGESTED_FOR) and follows them. Search, procedure pages and prices
# read the list, never the specialities.
module ProcedureChoice
  extend ActiveSupport::Concern

  included do
    has_many :dentist_services, dependent: :destroy
    has_many :services, through: :dentist_services
  end

  class_methods do
    # Working places at approved clinics that have a price row for one of `services` that this
    # dentist does: what makes a dentist findable by a procedure.
    def offers(services)
      ClinicMembership.unscoped.listed.joins(clinic: :clinic_services)
                      .joins('INNER JOIN dentist_services ON dentist_services.service_id = clinic_services.service_id ' \
                             'AND dentist_services.dentist_profile_id = clinic_memberships.dentist_profile_id')
                      .where(clinic_services: { service_id: services })
    end
  end

  def procedures_confirmed? = procedures_confirmed_at.present?

  # The dentist's answer. Anything may be ticked, nothing is moderated.
  def confirm_procedures!(service_ids)
    transaction do
      replace_procedures(Service.where(id: service_ids).ids)
      update_column(:procedures_confirmed_at, Time.current) # rubocop:disable Rails/SkipsModelValidations
    end
  end

  def suggest_procedures!
    return if new_record? || destroyed? || procedures_confirmed?

    slugs = Specialization.joins(:dentist_specializations)
                          .where(dentist_specializations: { dentist_profile_id: id }).pluck(:slug)
    replace_procedures(Service.all.select { |service| service.suggested_for?(slugs) }.map(&:id))
  end

  private

  def replace_procedures(ids)
    DentistService.where(dentist_profile_id: id).where.not(service_id: ids).delete_all
    rows = ids.map { |service_id| { dentist_profile_id: id, service_id: } }
    # The unique index is the check; rows carry nothing else to validate.
    DentistService.insert_all(rows, unique_by: %i[dentist_profile_id service_id]) if rows.any? # rubocop:disable Rails/SkipsModelValidations
    dentist_services.reset
    services.reset
  end
end
