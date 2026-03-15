# frozen_string_literal: true

require 'rails_helper'
# rubocop:disable RSpec/ExampleLength, Metrics/MethodLength, RSpec/MultipleMemoizedHelpers

RSpec.describe 'GraphQL mutations', type: :request do
  let(:create_clinic_mutation) do
    <<~GRAPHQL
      mutation CreateClinic($input: CreateClinicInput!) {
        createClinic(input: $input) {
          clinic {
            id
            status
          }
          errors {
            code
          }
        }
      }
    GRAPHQL
  end

  let(:upsert_dentist_profile_mutation) do
    <<~GRAPHQL
      mutation UpsertDentistProfile($input: UpsertDentistProfileInput!) {
        upsertDentistProfile(input: $input) {
          dentistProfile {
            id
            status
          }
          errors {
            code
          }
        }
      }
    GRAPHQL
  end

  let(:respond_clinic_membership_mutation) do
    <<~GRAPHQL
      mutation RespondClinicMembership($input: RespondClinicMembershipInput!) {
        respondClinicMembership(input: $input) {
          clinicMembership {
            id
            status
          }
          errors {
            code
          }
        }
      }
    GRAPHQL
  end

  let(:remove_clinic_membership_mutation) do
    <<~GRAPHQL
      mutation RemoveClinicMembership($input: RemoveClinicMembershipInput!) {
        removeClinicMembership(input: $input) {
          success
          errors {
            code
          }
        }
      }
    GRAPHQL
  end

  let(:update_clinic_mutation) do
    <<~GRAPHQL
      mutation UpdateClinic($input: UpdateClinicInput!) {
        updateClinic(input: $input) {
          clinic {
            id
            name
            city
            address
            phone
            email
            description
          }
          errors {
            code
          }
        }
      }
    GRAPHQL
  end

  let(:upsert_clinic_service_mutation) do
    <<~GRAPHQL
      mutation UpsertClinicService($input: UpsertClinicServiceInput!) {
        upsertClinicService(input: $input) {
          clinicService {
            id
            priceFrom
            priceTo
            notes
            service {
              id
              name
            }
            serviceVariant {
              id
              name
            }
          }
          errors {
            code
          }
        }
      }
    GRAPHQL
  end

  describe 'loginUser' do
    it 'returns a typed USER_NOT_FOUND error' do
      result = graphql_request(query: login_mutation, variables: login_variables)

      expect(result.dig('data', 'loginUser', 'user')).to be_nil
      expect(result.dig('data', 'loginUser', 'errors')).to eq([{ 'code' => 'USER_NOT_FOUND', 'field' => nil }])
    end

    def login_variables
      {
        input: {
          phone: '+77771234567',
          password: 'password123'
        }
      }
    end
  end

  describe 'createClinic' do
    it 'creates a pending clinic for the signed-in user' do
      user = create_user(
        phone: '+77010000001',
        email: 'owner@example.com',
        first_name: 'Clinic'
      )
      result = create_clinic_as(user)

      expect(result.dig('data', 'createClinic', 'errors')).to eq([])
      expect(result.dig('data', 'createClinic', 'clinic', 'status')).to eq('pending')

      clinic = Clinic.find(result.dig('data', 'createClinic', 'clinic', 'id'))
      expect(clinic).to be_pending
      expect(clinic.creator).to eq(user)
    end
  end

  describe 'upsertDentistProfile' do
    it 'creates a pending dentist profile' do
      user = create_user(
        phone: '+77010000003',
        email: 'dentist@example.com',
        first_name: 'Dentist'
      )
      specialization = Specialization.create!(name: 'Orthodontist')
      result = upsert_dentist_profile_as(user, specialization:)

      expect(result.dig('data', 'upsertDentistProfile', 'errors')).to eq([])
      expect(result.dig('data', 'upsertDentistProfile', 'dentistProfile', 'status')).to eq('pending')

      profile = user.reload.dentist_profile
      expect(profile).to be_present
      expect(profile).to be_pending
      expect(profile.specializations).to contain_exactly(specialization)
    end
  end

  describe 'respondClinicMembership' do
    it 'returns a typed access error when the dentist responds to the wrong pending side' do
      _clinic_owner, dentist_user, membership = create_pending_clinic_membership
      result = respond_to_membership_as(dentist_user, membership:, approve: true)

      expect(result.dig('data', 'respondClinicMembership', 'clinicMembership')).to be_nil
      expect(result.dig('data', 'respondClinicMembership', 'errors')).to eq(
        [{ 'code' => 'CLINIC_MEMBERSHIP_ACCESS_DENIED' }]
      )
    end

    it 'activates the membership when the clinic approves a pending clinic request' do
      clinic_owner, = create_pending_clinic_membership
      membership = ClinicMembership.last
      result = respond_to_membership_as(clinic_owner, membership:, approve: true)

      expect(result.dig('data', 'respondClinicMembership', 'errors')).to eq([])
      expect(result.dig('data', 'respondClinicMembership', 'clinicMembership', 'status')).to eq('active')
      expect(membership.reload).to be_active
    end

    it 'uses the clinic response path when the same user is both dentist and clinic admin' do
      user = create_user(
        phone: '+77010000007',
        email: 'dual-role@example.com',
        first_name: 'Dual'
      )
      clinic = create_approved_clinic(
        name: 'Dual Role Clinic',
        phone: '+77010000008',
        email: 'dual-clinic@example.com'
      )
      create_clinic_admin(clinic:, user:)
      dentist_profile = DentistProfile.create!(user:, status: :approved)
      membership = ClinicMembership.create!(
        clinic:,
        dentist_profile:,
        status: :pending_clinic,
        confirmed_by_dentist_at: Time.current
      )

      result = respond_to_membership_as(user, membership:, approve: false)

      expect(result.dig('data', 'respondClinicMembership', 'errors')).to eq([])
      expect(result.dig('data', 'respondClinicMembership', 'clinicMembership', 'status')).to eq('rejected')
      expect(membership.reload).to be_rejected
    end
  end

  describe 'removeClinicMembership' do
    it 'removes an active dentist from a managed clinic' do
      clinic_owner, _dentist_user, membership = create_active_clinic_membership
      result = remove_membership_as(clinic_owner, membership:)

      expect(result.dig('data', 'removeClinicMembership', 'errors')).to eq([])
      expect(result.dig('data', 'removeClinicMembership', 'success')).to be(true)
      expect(ClinicMembership.exists?(membership.id)).to be(false)
    end
  end

  describe 'updateClinic' do
    it 'updates a managed clinic' do
      clinic_owner = create_user(
        phone: '+77010000012',
        email: 'update-clinic-admin@example.com',
        first_name: 'Clinic Editor'
      )
      clinic = create_approved_clinic(
        name: 'Editable Clinic',
        phone: '+77010000013',
        email: 'editable@example.com'
      )
      create_clinic_admin(clinic:, user: clinic_owner)

      result = update_clinic_as(clinic_owner, clinic:)

      expect(result.dig('data', 'updateClinic', 'errors')).to eq([])
      expect(result.dig('data', 'updateClinic', 'clinic', 'name')).to eq('Updated Clinic')
      expect(clinic.reload.name).to eq('Updated Clinic')
      expect(clinic.description).to eq('Updated clinic description')
    end
  end

  describe 'upsertClinicService' do
    it 'adds a priced service to a managed clinic' do
      clinic_owner = create_user(
        phone: '+77010000015',
        email: 'service-admin@example.com',
        first_name: 'Service Admin'
      )
      clinic = create_approved_clinic(
        name: 'Service Clinic',
        phone: '+77010000016',
        email: 'service-clinic@example.com'
      )
      create_clinic_admin(clinic:, user: clinic_owner)
      service = Service.create!(name: 'Consultation', category: 'General')
      variant = ServiceVariant.create!(service:, name: 'Initial consultation', position: 1)

      result = upsert_clinic_service_as(clinic_owner, clinic:, service_variant: variant)

      expect(result.dig('data', 'upsertClinicService', 'errors')).to eq([])
      expect(result.dig('data', 'upsertClinicService', 'clinicService', 'service', 'name')).to eq('Consultation')
      expect(clinic.reload.clinic_services.count).to eq(1)
    end
  end

  def create_user(phone:, email:, first_name:)
    User.create!(
      phone:,
      email:,
      password: 'password123',
      password_confirmation: 'password123',
      first_name:
    )
  end

  def create_pending_clinic_membership
    clinic_owner = create_user(
      phone: '+77010000004',
      email: 'clinic-admin@example.com',
      first_name: 'Admin'
    )
    dentist_user = create_user(
      phone: '+77010000005',
      email: 'dentist-member@example.com',
      first_name: 'Member'
    )
    clinic = create_approved_clinic
    create_clinic_admin(clinic:, user: clinic_owner)
    dentist_profile = DentistProfile.create!(user: dentist_user, status: :approved)
    membership = ClinicMembership.create!(
      clinic:,
      dentist_profile:,
      status: :pending_clinic,
      confirmed_by_dentist_at: Time.current
    )

    [clinic_owner, dentist_user, membership]
  end

  def create_active_clinic_membership
    clinic_owner = create_user(
      phone: '+77010000009',
      email: 'active-clinic-admin@example.com',
      first_name: 'Active Admin'
    )
    dentist_user = create_user(
      phone: '+77010000010',
      email: 'active-dentist@example.com',
      first_name: 'Active Dentist'
    )
    clinic = create_approved_clinic(
      name: 'Active Team Clinic',
      phone: '+77010000011',
      email: 'active-clinic@example.com'
    )
    create_clinic_admin(clinic:, user: clinic_owner)
    dentist_profile = DentistProfile.create!(user: dentist_user, status: :approved)
    membership = ClinicMembership.create!(
      clinic:,
      dentist_profile:,
      status: :active,
      confirmed_by_dentist_at: Time.current,
      confirmed_by_clinic_at: Time.current
    )

    [clinic_owner, dentist_user, membership]
  end

  def create_clinic_as(user)
    login_as(user)
    graphql_request(
      query: create_clinic_mutation,
      variables: {
        input: {
          name: 'Smile Point',
          city: 'Almaty',
          address: 'Abay 10',
          phone: '+77010000002',
          email: 'smile@example.com'
        }
      }
    )
  end

  def upsert_dentist_profile_as(user, specialization:)
    login_as(user)
    graphql_request(
      query: upsert_dentist_profile_mutation,
      variables: {
        input: {
          bio: 'Experienced dentist',
          yearsOfExperience: 7,
          specializationIds: [specialization.id]
        }
      }
    )
  end

  def respond_to_membership_as(user, membership:, approve:)
    login_as(user)
    graphql_request(
      query: respond_clinic_membership_mutation,
      variables: {
        input: {
          id: membership.id,
          approve:
        }
      }
    )
  end

  def remove_membership_as(user, membership:)
    login_as(user)
    graphql_request(
      query: remove_clinic_membership_mutation,
      variables: {
        input: {
          id: membership.id
        }
      }
    )
  end

  def update_clinic_as(user, clinic:)
    login_as(user)
    graphql_request(
      query: update_clinic_mutation,
      variables: {
        input: {
          id: clinic.id,
          name: 'Updated Clinic',
          description: 'Updated clinic description',
          city: 'Shymkent',
          address: 'Tauke Khan 17',
          phone: '+77010000014',
          email: 'updated-clinic@example.com'
        }
      }
    )
  end

  def upsert_clinic_service_as(user, clinic:, service_variant:)
    login_as(user)
    graphql_request(
      query: upsert_clinic_service_mutation,
      variables: {
        input: {
          clinicId: clinic.id,
          serviceVariantId: service_variant.id,
          priceFrom: 5000,
          priceTo: 12_000,
          notes: 'Первичный прием'
        }
      }
    )
  end

  def create_approved_clinic(name: 'Dental Hub', phone: '+77010000006', email: 'hub@example.com')
    Clinic.create!(
      name:,
      city: 'Astana',
      address: 'Turan 5',
      phone:,
      email:,
      status: :approved
    )
  end

  def create_clinic_admin(clinic:, user:)
    ClinicAdmin.create!(
      clinic:,
      user:,
      invited_by: user,
      status: :active,
      invited_at: Time.current,
      accepted_at: Time.current
    )
  end
end
# rubocop:enable RSpec/ExampleLength, Metrics/MethodLength, RSpec/MultipleMemoizedHelpers
