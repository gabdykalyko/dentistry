# frozen_string_literal: true

require 'rails_helper'
# rubocop:disable RSpec/MultipleExpectations

RSpec.describe 'GraphQL appointments', type: :request do
  let(:create_appointment_request_mutation) do
    <<~GRAPHQL
      mutation CreateAppointmentRequest($input: CreateAppointmentRequestInput!) {
        createAppointmentRequest(input: $input) {
          appointment {
            id
            status
            comment
            requestedAt
            clinic {
              id
            }
            dentistProfile {
              id
            }
          }
          errors {
            code
            field
          }
        }
      }
    GRAPHQL
  end

  let(:my_appointment_requests_query) do
    <<~GRAPHQL
      query GetMyAppointmentRequests {
        myAppointmentRequests {
          id
          status
          comment
          clinic {
            id
            name
          }
          dentistProfile {
            id
            fullName
          }
        }
      }
    GRAPHQL
  end

  let(:incoming_appointment_requests_query) do
    <<~GRAPHQL
      query GetIncomingAppointmentRequests {
        incomingAppointmentRequests {
          id
          status
          patientName
          patientTelegramUrl
          clinic {
            id
            name
          }
          dentistProfile {
            id
            fullName
          }
        }
      }
    GRAPHQL
  end

  let(:update_appointment_status_mutation) do
    <<~GRAPHQL
      mutation UpdateAppointmentStatus($input: UpdateAppointmentStatusInput!) {
        updateAppointmentStatus(input: $input) {
          appointment {
            id
            status
          }
          errors {
            code
            field
          }
        }
      }
    GRAPHQL
  end

  describe 'createAppointmentRequest' do
    it 'creates a pending appointment request for an authenticated patient' do
      patient = create_user(phone: '+77020000001', email: 'patient@example.com', first_name: 'Patient')
      dentist_profile, clinic = create_approved_dentist_with_clinic
      login_as(patient)

      result = graphql_request(
        query: create_appointment_request_mutation,
        variables: {
          input: {
            dentistProfileId: dentist_profile.id,
            clinicId: clinic.id,
            requestedAt: 2.days.from_now.change(hour: 10).iso8601,
            comment: 'Нужна консультация по брекетам'
          }
        }
      )

      expect(result.dig('data', 'createAppointmentRequest', 'errors')).to eq([])

      payload = result.dig('data', 'createAppointmentRequest', 'appointment')
      expect(payload['status']).to eq('pending')
      expect(payload['comment']).to eq('Нужна консультация по брекетам')

      appointment = Appointment.find(payload['id'])
      expect(appointment.patient).to eq(patient)
      expect(appointment.dentist_profile).to eq(dentist_profile)
      expect(appointment.clinic).to eq(clinic)
    end

    # The model checks availability and then inserts, which is a race. The
    # partial unique index is what actually stops the double booking; this
    # proves the database refuses it even when the check is bypassed entirely.
    it 'refuses a request from someone who has not signed in' do
      dentist_profile, clinic = create_approved_dentist_with_clinic

      result = graphql_request(
        query: create_appointment_request_mutation,
        variables: { input: { dentistProfileId: dentist_profile.id, clinicId: clinic.id,
                              requestedAt: 2.days.from_now.change(hour: 10).iso8601 } }
      )

      expect(result.dig('errors', 0, 'extensions', 'code')).to eq('UNAUTHENTICATED')
      expect(Appointment.count).to eq(0)
    end

    it 'caps how many requests one account can file in an hour, and says so' do
      patient = create_user(phone: '+77020000009', email: 'capped@example.com', first_name: 'Patient')
      dentist_profile, clinic = create_approved_dentist_with_clinic
      login_as(patient)
      Appointment::PATIENT_REQUESTS_PER_WINDOW.times do |i|
        Appointment.create!(patient:, dentist_profile:, clinic:, status: :pending,
                            requested_at: (i + 2).days.from_now.change(hour: 10))
      end

      result = graphql_request(
        query: create_appointment_request_mutation,
        variables: { input: { dentistProfileId: dentist_profile.id, clinicId: clinic.id,
                              requestedAt: 30.days.from_now.change(hour: 10).iso8601 } }
      )

      expect(result.dig('data', 'createAppointmentRequest',
                        'errors')).to eq([{ 'code' => 'TOO_MANY_APPOINTMENT_REQUESTS', 'field' => nil }])
    end

    it 'refuses a second live appointment on the same half hour' do
      dentist_profile, clinic = create_approved_dentist_with_clinic
      at = 2.days.from_now.change(hour: 10)
      attributes = {
        dentist_profile:, clinic:, requested_at: at, status: :pending,
        guest_name: 'Первый', guest_phone: '+77015550041'
      }
      Appointment.create!(**attributes)

      expect { Appointment.new(**attributes, guest_name: 'Второй').save(validate: false) }
        .to raise_error(ActiveRecord::ExclusionViolation)
    end

    it 'frees the half hour again once the first appointment is called off' do
      dentist_profile, clinic = create_approved_dentist_with_clinic
      at = 2.days.from_now.change(hour: 10)
      first = Appointment.create!(
        dentist_profile:, clinic:, requested_at: at, status: :pending,
        guest_name: 'Первый', guest_phone: '+77015550042'
      )
      first.update!(status: :cancelled)

      second = Appointment.new(
        dentist_profile:, clinic:, requested_at: at, status: :pending,
        guest_name: 'Второй', guest_phone: '+77015550043'
      )

      expect(second.save(validate: false)).to be(true)
    end

    it 'refuses a time the dentist does not work, once a schedule exists' do
      patient = create_user(phone: '+77020000011', email: 'slot-patient@example.com', first_name: 'Patient')
      dentist_profile, clinic = create_approved_dentist_with_clinic
      membership = dentist_profile.clinic_memberships.active.first
      tomorrow = Date.current + 1
      WorkSchedule.create!(clinic_membership: membership, weekday: tomorrow.wday, starts_at: '09:00', ends_at: '10:00')
      login_as(patient)

      result = graphql_request(
        query: create_appointment_request_mutation,
        variables: {
          input: {
            dentistProfileId: dentist_profile.id,
            clinicId: clinic.id,
            requestedAt: Time.zone.local(tomorrow.year, tomorrow.month, tomorrow.day, 21, 0).iso8601
          }
        }
      )

      expect(result.dig('data', 'createAppointmentRequest', 'appointment')).to be_nil
      expect(result.dig('data', 'createAppointmentRequest', 'errors').pluck('code')).to eq(['SLOT_UNAVAILABLE'])
    end

    it 'accepts a time the dentist does work' do
      patient = create_user(phone: '+77020000012', email: 'slot-patient-2@example.com', first_name: 'Patient')
      dentist_profile, clinic = create_approved_dentist_with_clinic
      membership = dentist_profile.clinic_memberships.active.first
      tomorrow = Date.current + 1
      WorkSchedule.create!(clinic_membership: membership, weekday: tomorrow.wday, starts_at: '09:00', ends_at: '10:00')
      login_as(patient)

      result = graphql_request(
        query: create_appointment_request_mutation,
        variables: {
          input: {
            dentistProfileId: dentist_profile.id,
            clinicId: clinic.id,
            requestedAt: Time.zone.local(tomorrow.year, tomorrow.month, tomorrow.day, 9, 30).iso8601
          }
        }
      )

      expect(result.dig('data', 'createAppointmentRequest', 'errors')).to eq([])
    end

    it 'still accepts any time when the clinic publishes no schedule' do
      patient = create_user(phone: '+77020000013', email: 'slot-patient-3@example.com', first_name: 'Patient')
      dentist_profile, clinic = create_approved_dentist_with_clinic
      login_as(patient)

      result = graphql_request(
        query: create_appointment_request_mutation,
        variables: {
          input: {
            dentistProfileId: dentist_profile.id,
            clinicId: clinic.id,
            requestedAt: 4.days.from_now.change(hour: 19, min: 30).iso8601
          }
        }
      )

      expect(result.dig('data', 'createAppointmentRequest', 'errors')).to eq([])
    end

    it 'returns a typed mismatch error when the clinic does not belong to the dentist' do
      patient = create_user(phone: '+77020000002', email: 'patient-2@example.com', first_name: 'Patient')
      dentist_profile, = create_approved_dentist_with_clinic
      other_clinic = create_approved_clinic(name: 'Other Clinic', phone: '+77020000003', email: 'other@example.com')
      login_as(patient)

      result = graphql_request(
        query: create_appointment_request_mutation,
        variables: {
          input: {
            dentistProfileId: dentist_profile.id,
            clinicId: other_clinic.id,
            requestedAt: 3.days.from_now.change(hour: 10).iso8601
          }
        }
      )

      expect(result.dig('data', 'createAppointmentRequest', 'appointment')).to be_nil
      expect(result.dig('data', 'createAppointmentRequest', 'errors')).to eq(
        [{ 'code' => 'DENTIST_CLINIC_MISMATCH', 'field' => 'clinicId' }]
      )
    end
  end

  describe 'myAppointmentRequests' do
    it 'returns only the current user appointments ordered by request time desc' do
      patient = create_user(phone: '+77020000004', email: 'patient-4@example.com', first_name: 'Patient')
      other_patient = create_user(phone: '+77020000005', email: 'patient-5@example.com', first_name: 'Other')
      dentist_profile, clinic = create_approved_dentist_with_clinic

      older_appointment = Appointment.create!(
        patient:,
        dentist_profile:,
        clinic:,
        requested_at: 5.days.from_now.change(hour: 10),
        comment: 'Старая заявка'
      )
      newer_appointment = Appointment.create!(
        patient:,
        dentist_profile:,
        clinic:,
        requested_at: 7.days.from_now.change(hour: 10),
        comment: 'Новая заявка'
      )
      Appointment.create!(
        patient: other_patient,
        dentist_profile:,
        clinic:,
        requested_at: 9.days.from_now.change(hour: 10),
        comment: 'Чужая заявка'
      )
      login_as(patient)

      result = graphql_request(query: my_appointment_requests_query)

      expect(result.dig('data', 'myAppointmentRequests')).to eq(
        [
          {
            'id' => newer_appointment.id,
            'status' => 'pending',
            'comment' => 'Новая заявка',
            'clinic' => { 'id' => clinic.id, 'name' => clinic.name },
            'dentistProfile' => { 'id' => dentist_profile.id, 'fullName' => dentist_profile.user.first_name }
          },
          {
            'id' => older_appointment.id,
            'status' => 'pending',
            'comment' => 'Старая заявка',
            'clinic' => { 'id' => clinic.id, 'name' => clinic.name },
            'dentistProfile' => { 'id' => dentist_profile.id, 'fullName' => dentist_profile.user.first_name }
          }
        ]
      )
    end
  end

  describe 'incomingAppointmentRequests' do
    it 'returns clinic-managed incoming requests with a way to write to the patient' do
      clinic_owner = create_user(phone: '+77020000020', email: 'clinic-owner@example.com', first_name: 'Owner')
      dentist_profile, clinic = create_approved_dentist_with_clinic
      ClinicAdmin.create!(clinic:, user: clinic_owner, status: :active, accepted_at: Time.current)

      patient = User.create!(first_name: 'Алия', telegram_id: 555_001, telegram_username: 'aliya', password: 'password123')
      appointment = Appointment.create!(
        dentist_profile:,
        clinic:,
        patient:,
        requested_at: 2.days.from_now.change(hour: 10),
        comment: 'Хочу консультацию'
      )
      login_as(clinic_owner)

      result = graphql_request(query: incoming_appointment_requests_query)

      expect(result.dig('data', 'incomingAppointmentRequests')).to eq(
        [
          {
            'id' => appointment.id,
            'status' => 'pending',
            'patientName' => 'Алия',
            'patientTelegramUrl' => 'https://t.me/aliya',
            'clinic' => { 'id' => clinic.id, 'name' => clinic.name },
            'dentistProfile' => { 'id' => dentist_profile.id, 'fullName' => dentist_profile.user.first_name }
          }
        ]
      )
    end
  end

  describe 'updateAppointmentStatus' do
    it 'allows a clinic admin to confirm an incoming appointment' do
      clinic_owner = create_user(phone: '+77020000021', email: 'clinic-owner-2@example.com', first_name: 'Manager')
      dentist_profile, clinic = create_approved_dentist_with_clinic
      ClinicAdmin.create!(clinic:, user: clinic_owner, status: :active, accepted_at: Time.current)
      appointment = Appointment.create!(
        dentist_profile:,
        clinic:,
        guest_name: 'Гость',
        guest_phone: '+77771230000',
        requested_at: 3.days.from_now.change(hour: 10)
      )
      login_as(clinic_owner)

      result = graphql_request(
        query: update_appointment_status_mutation,
        variables: {
          input: {
            id: appointment.id,
            status: 'confirmed'
          }
        }
      )

      expect(result.dig('data', 'updateAppointmentStatus', 'errors')).to eq([])
      expect(result.dig('data', 'updateAppointmentStatus', 'appointment', 'status')).to eq('confirmed')
      expect(appointment.reload).to be_confirmed
      expect(appointment.responded_at).to be_present
      answered = AnalyticsEvent.find_by!(name: 'request_answered')
      expect(answered.properties).to eq('status' => 'confirmed', 'hours' => 0)
    end

    # A patient could only ever wait before: calling off a visit was the
    # clinic's privilege, which is not how anyone expects a booking to work.
    context 'when the patient acts on their own visit' do
      # A round time, because slots fall on the half hour and one of these
      # examples checks that cancelling puts the slot back on offer.
      def patient_appointment(status: :pending)
        patient = create_user(phone: '+77020000031', email: 'own-patient@example.com', first_name: 'Patient')
        dentist_profile, clinic = create_approved_dentist_with_clinic
        requested_at = 3.days.from_now.change(hour: 10, min: 0, sec: 0)
        appointment = Appointment.create!(patient:, dentist_profile:, clinic:, requested_at:, status:)

        [patient, appointment]
      end

      def act(appointment, status)
        graphql_request(
          query: update_appointment_status_mutation,
          variables: { input: { id: appointment.id, status: } }
        )
      end

      it 'cancels a request that is still pending' do
        patient, appointment = patient_appointment
        login_as(patient)

        result = act(appointment, 'cancelled')

        expect(result.dig('data', 'updateAppointmentStatus', 'errors')).to eq([])
        expect(appointment.reload).to be_cancelled
      end

      it 'cancels a visit the clinic already confirmed' do
        patient, appointment = patient_appointment(status: :confirmed)
        login_as(patient)

        act(appointment, 'cancelled')

        expect(appointment.reload).to be_cancelled
      end

      it 'frees the slot again' do
        patient, appointment = patient_appointment(status: :confirmed)
        membership = appointment.dentist_profile.clinic_memberships.active.first
        WorkSchedule.create!(clinic_membership: membership, weekday: appointment.requested_at.wday,
                             starts_at: '00:00', ends_at: '23:30')
        finder = Appointments::Services::SlotFinder.new(membership)
        taken_at = appointment.requested_at.change(sec: 0, usec: 0)
        expect(finder.slots_on(taken_at.to_date)).not_to include(taken_at)

        login_as(patient)
        act(appointment, 'cancelled')

        expect(Appointments::Services::SlotFinder.new(membership).slots_on(taken_at.to_date)).to include(taken_at)
      end

      it 'refuses to confirm their own visit — that is the clinic\'s word' do
        patient, appointment = patient_appointment
        login_as(patient)

        result = act(appointment, 'confirmed')

        expect(result.dig('data', 'updateAppointmentStatus', 'errors').pluck('code')).to eq(['INVALID_APPOINTMENT_STATUS'])
        expect(appointment.reload).to be_pending
      end

      it 'refuses to mark it completed' do
        patient, appointment = patient_appointment(status: :confirmed)
        login_as(patient)

        result = act(appointment, 'completed')

        expect(result.dig('data', 'updateAppointmentStatus', 'errors').pluck('code')).to eq(['INVALID_APPOINTMENT_STATUS'])
        expect(appointment.reload).to be_confirmed
      end

      it 'refuses to touch somebody else\'s visit' do
        _patient, appointment = patient_appointment
        stranger = create_user(phone: '+77020000032', email: 'stranger@example.com', first_name: 'Stranger')
        login_as(stranger)

        result = act(appointment, 'cancelled')

        expect(result.dig('data', 'updateAppointmentStatus', 'errors').pluck('code'))
          .to eq(['APPOINTMENT_ACCESS_DENIED'])
        expect(appointment.reload).to be_pending
      end
    end
  end

  def create_user(phone:, email:, first_name:)
    User.create!(
      phone:,
      email:,
      first_name:,
      password: 'password123',
      password_confirmation: 'password123'
    )
  end

  def create_approved_dentist_with_clinic
    user = create_user(phone: '+77020000010', email: 'dentist-appointment@example.com', first_name: 'Aigerim')
    clinic = create_approved_clinic
    dentist_profile = DentistProfile.create!(user:, status: :approved)
    ClinicMembership.create!(
      clinic:,
      dentist_profile:,
      status: :active,
      confirmed_by_clinic_at: Time.current,
      confirmed_by_dentist_at: Time.current
    )

    [dentist_profile, clinic]
  end

  def create_approved_clinic(name: 'Dental Hub', phone: '+77020000011', email: 'hub-appointment@example.com')
    Clinic.create!(
      name:,
      description: 'Friendly clinic',
      city: 'Алматы',
      address: 'ул. Абая 1',
      phone:,
      email:,
      status: :approved,
      submitted_at: 2.days.ago,
      reviewed_at: 1.day.ago
    )
  end
end
# rubocop:enable RSpec/MultipleExpectations
