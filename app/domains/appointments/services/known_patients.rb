# frozen_string_literal: true

module Appointments
  module Services
    # Who has this phone among the people this clinic itself wrote in: a family
    # may share one number. Only the whole number is looked up, and only among
    # this clinic's visits: another clinic's patients are not hinted at, not
    # even by «not found here, but…».
    class KnownPatients
      Patient = Data.define(:name, :visits, :last_on, :no_shows)

      LIMIT = 5

      def self.by_phone(clinic, phone)
        number = User.normalize_phone_number(phone)
        return [] unless number&.match?(/\A\+7\d{10}\z/)

        clinic.appointments.where(guest_phone: number).where.not(status: %i[rejected cancelled]).order(requested_at: :desc)
              .group_by { |visit| visit.guest_name.downcase }.values.first(LIMIT).map { |visits| patient(visits) }
      end

      def self.patient(visits)
        came = visits.select(&:completed?)
        Patient.new(name: visits.first.guest_name, visits: came.size, last_on: came.first&.requested_at&.to_date,
                    no_shows: visits.count(&:no_show?))
      end
      private_class_method :patient
    end
  end
end
