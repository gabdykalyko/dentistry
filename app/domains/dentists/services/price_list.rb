# frozen_string_literal: true

module Dentists
  module Services
    # The price list on a dentist's profile. Prices belong to the clinics (a
    # clinic admin edits them in the account, staff in the panel), so this is
    # what each of the dentist's clinics charges: the visit price of each
    # clinic first, then procedure by procedure. Rows without any price are
    # left out. One query for the procedures.
    class PriceList
      Row = Data.define(:clinic, :service, :variant, :from, :to) do
        def visit? = service.nil?
      end

      CONSULTATION = 'konsultaciya-i-osmotr'

      # `service_ids`: what the dentist does (ProcedureChoice); the clinics'
      # other procedures are left out.
      def self.for(memberships, service_ids:)
        clinics = memberships.map(&:clinic).index_by(&:id)
        visits = memberships.select(&:consultation_price).map do |membership|
          Row.new(clinic: membership.clinic, service: nil, variant: nil, from: membership.consultation_price, to: nil)
        end
        rows = procedures(clinics).select { |row| service_ids.include?(row.service.id) }
        # The doctor's own price of a visit stands; the clinic's consultation
        # beside it would read as a second, different one.
        priced_visits = visits.map { |row| row.clinic.id }
        visits + rows.reject { |row| row.service.slug == CONSULTATION && priced_visits.include?(row.clinic.id) }
      end

      def self.procedures(clinics)
        rows = ClinicService.where(clinic_id: clinics.keys).where('price_from IS NOT NULL OR price_to IS NOT NULL')
                            .includes(:service, :service_variant).map do |row|
          Row.new(clinic: clinics[row.clinic_id], service: row.service, variant: row.service_variant,
                  from: row.price_from, to: row.price_to)
        end
        rows.sort_by { |row| [row.service.position, row.service.name, row.variant&.position.to_i, row.clinic.name] }
      end
      private_class_method :procedures
    end
  end
end
