# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'GraphQL dentists', type: :request do
  let(:dentists_query) do
    <<~GRAPHQL
      query GetDentists($city: String, $query: String) {
        dentists(city: $city, query: $query) {
          id
          fullName
          clinics {
            id
            name
            city
          }
          specializations {
            id
            name
          }
        }
      }
    GRAPHQL
  end

  it 'filters approved dentists by query and city' do
    matching_user = create_user(phone: '+77030000001', email: 'matching@example.com', first_name: 'Aruzhan', last_name: 'Saparova')
    other_user = create_user(phone: '+77030000002', email: 'other@example.com', first_name: 'Madi', last_name: 'Temirov')

    matching_specialization = Specialization.create!(name: 'Ортодонт')
    other_specialization = Specialization.create!(name: 'Терапевт')

    almaty_clinic = create_approved_clinic(name: 'Smile City', city: 'Алматы')
    astana_clinic = create_approved_clinic(name: 'Smile City Astana', city: 'Астана', phone: '+77030000003', email: 'astana@example.com')

    matching_dentist = DentistProfile.create!(
      user: matching_user,
      status: :approved,
      years_of_experience: 9,
      specializations: [matching_specialization]
    )
    other_dentist = DentistProfile.create!(
      user: other_user,
      status: :approved,
      years_of_experience: 5,
      specializations: [other_specialization]
    )

    ClinicMembership.create!(
      clinic: almaty_clinic,
      dentist_profile: matching_dentist,
      status: :active,
      confirmed_by_clinic_at: Time.current,
      confirmed_by_dentist_at: Time.current
    )
    ClinicMembership.create!(
      clinic: astana_clinic,
      dentist_profile: other_dentist,
      status: :active,
      confirmed_by_clinic_at: Time.current,
      confirmed_by_dentist_at: Time.current
    )

    result = graphql_request(
      query: dentists_query,
      variables: {
        city: 'Алматы',
        query: 'ортод'
      }
    )

    expect(result.dig('data', 'dentists')).to eq(
      [
        {
          'id' => matching_dentist.id,
          'fullName' => 'Aruzhan Saparova',
          'clinics' => [
            {
              'id' => almaty_clinic.id,
              'name' => 'Smile City',
              'city' => 'Алматы'
            }
          ],
          'specializations' => [
            {
              'id' => matching_specialization.id,
              'name' => 'Ортодонт'
            }
          ]
        }
      ]
    )
  end

  it 'finds dentists by a procedure offered at their clinic' do
    user = create_user(phone: '+77030000004', email: 'implant@example.com', first_name: 'Dana', last_name: 'Yerlan')
    clinic = create_approved_clinic(name: 'Dental Loft', city: 'Алматы', phone: '+77030000005', email: 'loft@example.com')
    service = Service.create!(name: 'Имплантация зуба', category: 'Хирургия')
    ClinicService.create!(clinic:, service:, price_from: 150_000)

    dentist = DentistProfile.create!(
      user:,
      status: :approved,
      years_of_experience: 7,
      specializations: [Specialization.create!(name: 'Хирург')]
    )
    ClinicMembership.create!(
      clinic:,
      dentist_profile: dentist,
      status: :active,
      confirmed_by_clinic_at: Time.current,
      confirmed_by_dentist_at: Time.current
    )

    result = graphql_request(query: dentists_query, variables: { city: 'Алматы', query: 'имплант' })

    expect(result.dig('data', 'dentists').map { |row| row['id'] }).to eq([dentist.id])
  end

  def create_user(phone:, email:, first_name:, last_name:)
    User.create!(
      phone:,
      email:,
      first_name:,
      last_name:,
      password: 'password123',
      password_confirmation: 'password123'
    )
  end

  def create_approved_clinic(name:, city:, phone: '+77030000010', email: 'clinic@example.com')
    Clinic.create!(
      name:,
      description: 'Friendly clinic',
      city:,
      address: 'ул. Абая 10',
      phone:,
      email:,
      status: :approved,
      submitted_at: 2.days.ago,
      reviewed_at: 1.day.ago
    )
  end
end
