# frozen_string_literal: true

require_relative 'people'
require_relative 'bookings'
require_relative 'working_days'
require_relative 'images'
require_relative 'pictures'
require_relative 'portfolio'

module DemoData
  # Creates what is missing and leaves what is there, so it can be run again.
  # A second run also moves demo requests that were still waiting or confirmed,
  # and whose time has passed, to new free times.
  class Fill
    def call
      CatalogueSeeds.specializations
      CatalogueSeeds.services
      ProcedureGuideSeeds.apply!

      People.new.call
      # Clinics made before a procedure was in the catalogue.
      Prices.top_up!
      # Before the scattered requests, which then find the times left free.
      WorkingDays.new.call
      Bookings.new.call
    end

    def summary
      {
        clinics: ::Clinic.where(id: DemoData.ids(:clinic)).count,
        dentists: DentistProfile.where(id: DemoData.ids(:dentist)).count,
        appointments: Appointment.where(id: DemoData.ids(:appointment)).group(:status).count,
        calendar_visits: Appointment.where(entered_by_id: DemoData.ids(:owner)).count,
        reviews: Review.where(author_id: DemoData.ids(:patient)).count,
        cases: DentistCase.where(id: DemoData.ids(:case)).count
      }
    end
  end
end
