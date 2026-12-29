# frozen_string_literal: true

module DemoData
  # Takes out the demo records and whatever hangs off them. Real accounts,
  # clinics and dentists stay. What a real person did *with* a demo record goes
  # with it: a request to a demo dentist, a report on a demo case, a seat or a
  # place in a demo clinic's team.
  class Remove
    def call
      clinics = ::Clinic.where(id: DemoData.ids(:clinic)).to_a
      users = User.where(id: DemoData.ids(:owner) + DemoData.ids(:dentist) + DemoData.ids(:patient)).to_a
      dentists = DentistProfile.where(id: DemoData.ids(:dentist))
                               .or(DentistProfile.where(user_id: users.map(&:id))).to_a

      counts = { real_requests: real_requests(clinics, dentists, users) }
      appointments(clinics, dentists, users).find_each(&:destroy!)
      unreview_posts(dentists)
      memberships(clinics, dentists).find_each(&:destroy!)
      [clinics, dentists, users].each { |records| records.each { |record| record.reload.destroy! } }

      counts.merge(clinics: clinics.size, dentists: dentists.size, users: users.size)
    end

    private

    def appointments(clinics, dentists, users)
      Appointment.where(clinic_id: clinics.map(&:id))
                 .or(Appointment.where(dentist_profile_id: dentists.map(&:id)))
                 .or(Appointment.where(patient_id: users.map(&:id)))
    end

    # Worth saying out loud: testers' own requests that disappear with the demo.
    def real_requests(clinics, dentists, users)
      appointments(clinics, dentists, users).where.not(id: DemoData.ids(:appointment))
                                                 .where('entered_by_id IS NULL OR entered_by_id NOT IN (?)', DemoData.ids(:owner))
                                                 .where('patient_id IS NULL OR patient_id NOT IN (?)', DemoData.ids(:patient)).count
    end

    def memberships(clinics, dentists)
      ClinicMembership.where(clinic_id: clinics.map(&:id))
                      .or(ClinicMembership.where(dentist_profile_id: dentists.map(&:id)))
    end

    # A medical post cannot stay published without the dentist who checked it.
    def unreview_posts(dentists)
      Post.where(reviewed_by_dentist_id: dentists.map(&:id))
          .update_all(status: 'draft', reviewed_by_dentist_id: nil) # rubocop:disable Rails/SkipsModelValidations
    end
  end
end
