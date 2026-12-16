# frozen_string_literal: true

require 'rails_helper'

# The panel lets in moderators and admins alike, so what only an admin may do
# is enforced on the fields themselves: a moderator cannot make anyone (least
# of all themselves) an admin.
RSpec.describe 'Admin: what a moderator may not change', type: :request do
  let(:moderator) { User.create!(first_name: 'Модератор', role: :moderator, telegram_id: 760_001, password: 'x' * 32) }
  let(:admin) { User.create!(first_name: 'Админ', role: :admin, telegram_id: 760_002, password: 'x' * 32) }
  let(:patient) { User.create!(first_name: 'Пациент', telegram_id: 760_003, password: 'x' * 32) }

  it 'refuses a moderator changing anyone’s role, their own included' do
    login_as(moderator)

    put "/admin/resources/users/#{moderator.id}", params: { user: { role: 'admin', first_name: 'Модератор' } }
    put "/admin/resources/users/#{patient.id}", params: { user: { role: 'moderator', first_name: 'Пациентка' } }

    expect(moderator.reload).to be_moderator
    expect(patient.reload).to have_attributes(role: 'user', first_name: 'Пациентка')
  end

  it 'lets an admin change a role' do
    login_as(admin)

    put "/admin/resources/users/#{patient.id}", params: { user: { role: 'moderator' } }

    expect(patient.reload).to be_moderator
  end

  describe 'who runs a clinic, and whose a profile is' do
    let(:clinic) do
      Clinic.create!(name: 'Smile City', city: 'Алматы', address: 'Абая 10', phone: '+77030000760', email: 'staff@example.com',
                     status: :approved)
    end
    let(:owner) { User.create!(first_name: 'Владелец', telegram_id: 760_004, password: 'x' * 32) }
    let!(:seat) { ClinicAdmin.create!(clinic:, user: owner, role: :owner, status: :active) }
    let(:dentist) { DentistProfile.create!(user: User.create!(first_name: 'Врач', password: 'x' * 32), status: :approved) }

    it 'refuses a moderator a seat at a clinic, a change to one, or a profile moved to their account' do
      doctor = dentist.user
      login_as(moderator)

      post '/admin/resources/clinic_admins',
           params: { clinic_admin: { clinic_id: clinic.id, user_id: moderator.id, role: 'owner', status: 'active' } }
      put "/admin/resources/clinic_admins/#{seat.id}", params: { clinic_admin: { status: 'removed', user_id: moderator.id } }
      put "/admin/resources/dentist_profiles/#{dentist.id}", params: { dentist_profile: { user_id: moderator.id, bio: 'Новый' } }

      expect(ClinicAdmin.where(user: moderator)).to be_empty
      expect(seat.reload).to have_attributes(status: 'active', user_id: owner.id)
      expect(dentist.reload).to have_attributes(user_id: doctor.id, bio: 'Новый')
    end

    it 'lets an admin correct a seat' do
      login_as(admin)

      put "/admin/resources/clinic_admins/#{seat.id}", params: { clinic_admin: { role: 'admin' } }

      expect(seat.reload).to be_role_admin
    end
  end
end
