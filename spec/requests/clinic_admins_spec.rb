# frozen_string_literal: true

require 'rails_helper'

# Granting the right to run a clinic (docs/decisions.md, «Права на клинику»):
# an owner or admin makes an invitation link, the invitee accepts it signed
# in, an owner takes admins off. Every refusal is checked here at the
# boundary, for people who are not admins and for admins who were removed.
# rubocop:disable-next RSpec/MultipleMemoizedHelpers, RSpec/MultipleExpectations -- each grant or refusal is one story at the boundary, with its whole cast
RSpec.describe 'Clinic admins', type: :request do
  include ActiveJob::TestHelper

  def person(name, telegram_id, username: nil)
    User.create!(first_name: name, last_name: 'Тестова', telegram_id:, telegram_username: username, password: 'password123')
  end

  let(:owner) { person('Гульнара', 720_001) }
  let(:admin) { person('Айгерим', 720_002) }
  let(:stranger) { person('Ерлан', 720_003, username: 'erlan_dent') }
  let(:former) { person('Бывший', 720_004) }
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000720',
                   email: 'admins@example.com', status: :approved)
  end
  let!(:owner_seat) { ClinicAdmin.create!(clinic:, user: owner, invited_by: owner, role: :owner, status: :active, accepted_at: 2.days.ago) }
  let!(:admin_seat) { ClinicAdmin.create!(clinic:, user: admin, invited_by: owner, role: :admin, status: :active, accepted_at: 1.day.ago) }
  let!(:former_seat) do
    ClinicAdmin.create!(clinic:, user: former, invited_by: owner, role: :admin, status: :removed,
                        removed_at: 1.hour.ago, removed_by: owner)
  end

  def invitation_link
    URI(flash[:invite_link]).path
  end

  def token_from(link) = link.split('/').last

  describe 'inviting' do
    it 'gives an owner a link to share, once, and lists the invitation' do
      login_as(owner)

      expect { post "/account/clinics/#{clinic.id}/admin_invitations" }.to change(ClinicAdminInvitation, :count).by(1)

      expect(response).to redirect_to("/account/clinics/#{clinic.id}#admins")
      expect(invitation_link).to match(%r{\A/account/clinic-invitations/[\w-]{20,}\z})
      invitation = ClinicAdminInvitation.last
      expect(invitation.created_by).to eq(owner)
      expect(invitation.token_digest).not_to include(token_from(invitation_link))

      follow_redirect!
      expect(response.body).to include('Ссылка-приглашение готова', 'Приглашение по ссылке')
      get "/account/clinics/#{clinic.id}"
      expect(response.body).not_to include('Ссылка-приглашение готова')
    end

    it 'lets an admin invite too' do
      login_as(admin)

      expect { post "/account/clinics/#{clinic.id}/admin_invitations" }.to change(ClinicAdminInvitation, :count).by(1)
    end

    it 'sends an invitation for a @username through the bot, with the link' do
      stranger
      login_as(owner)

      expect { post "/account/clinics/#{clinic.id}/admin_invitations", params: { telegram_username: '@Erlan_Dent' } }
        .to have_enqueued_job(TelegramMessageJob).with(chat_id: 720_003,
                                                       text: a_string_including(
                                                         'Smile City', '/account/clinic-invitations/'
                                                       ))
      expect(ClinicAdminInvitation.last.telegram_username).to eq('Erlan_Dent')
    end

    it 'refuses a username Telegram would not allow' do
      login_as(owner)

      expect { post "/account/clinics/#{clinic.id}/admin_invitations", params: { telegram_username: 'a b' } }
        .not_to change(ClinicAdminInvitation, :count)
      expect(flash[:alert]).to include('Ник в Telegram')
    end

    it 'refuses a stranger, a removed admin and someone signed out' do
      login_as(stranger)
      expect { post "/account/clinics/#{clinic.id}/admin_invitations" }.not_to change(ClinicAdminInvitation, :count)
      expect(response).to redirect_to('/account/clinics')

      login_as(former)
      expect { post "/account/clinics/#{clinic.id}/admin_invitations" }.not_to change(ClinicAdminInvitation, :count)
      expect(response).to redirect_to('/account/clinics')
    end

    it 'refuses someone signed out' do
      expect { post "/account/clinics/#{clinic.id}/admin_invitations" }.not_to change(ClinicAdminInvitation, :count)
      expect(response).to redirect_to('/account/clinics')
    end
  end

  describe 'accepting' do
    let(:invitation) { ClinicAdminInvitation.issue!(clinic:, by: admin) }
    let(:path) { "/account/clinic-invitations/#{invitation.token}" }

    it 'asks a stranger to sign in on the page itself, and keeps the secret from referrers' do
      get path

      expect(response.body).to include('data-island="sign-in-button"')
      expect(response.headers['Referrer-Policy']).to eq('no-referrer')
    end

    it 'shows the signed-in invitee the clinic, and makes them an admin on acceptance' do
      login_as(stranger)

      get path
      expect(response.body).to include('Smile City', 'Айгерим Тестова приглашает вас')

      post path
      expect(response).to redirect_to("/account/clinics/#{clinic.id}")
      seat = ClinicAdmin.active.find_by!(clinic:, user: stranger)
      expect(seat).to have_attributes(role: 'admin', invited_by: admin)
      expect(seat.accepted_at).to be_present
      expect(invitation.reload).to have_attributes(accepted_by: stranger)

      get "/account/clinics/#{clinic.id}"
      expect(response).to have_http_status(:ok)
    end

    it 'works once' do
      login_as(stranger)
      post path

      login_as(person('Ещё', 720_010))
      expect { post path }.not_to change(ClinicAdmin, :count)
      get path
      expect(response.body).to include('уже использовано')
    end

    it 'refuses an expired invitation' do
      invitation.update!(expires_at: 1.minute.ago)
      login_as(stranger)

      expect { post path }.not_to change(ClinicAdmin, :count)
      get path
      expect(response.body).to include('Срок приглашения истёк')
    end

    it 'gives a removed admin a new seat, keeping the old one on record' do
      login_as(former)

      post path

      expect(ClinicAdmin.where(clinic:, user: former).pluck(:status)).to contain_exactly('removed', 'active')
      expect(former_seat.reload).to have_attributes(status: 'removed', removed_by: owner)
    end

    it 'takes away the links of an admin who is removed, so they cannot let themselves back in' do
      invitation
      login_as(owner)
      delete "/account/clinics/#{clinic.id}/admins/#{admin_seat.id}"
      expect(invitation.reload).to have_attributes(revoked_by: owner)

      login_as(admin)
      expect { post path }.not_to change(ClinicAdmin.active, :count)
      expect(ClinicAdmin.active.exists?(clinic:, user: admin)).to be(false)
    end

    it 'takes away the links of an admin who leaves' do
      invitation
      login_as(admin)
      delete "/account/clinics/#{clinic.id}/admins/#{admin_seat.id}"

      login_as(stranger)
      expect { post path }.not_to change(ClinicAdmin.active, :count)
    end

    it 'refuses a link whose author no longer runs the clinic, even if nobody revoked it' do
      invitation
      admin_seat.update!(status: :removed, removed_at: Time.current, removed_by: owner)
      login_as(stranger)

      expect { post path }.not_to change(ClinicAdmin.active, :count)
      get path
      expect(response.body).to include('уже использовано или отозвано')
    end

    it 'keeps the links of the admins who stay when another admin is removed' do
      kept = ClinicAdminInvitation.issue!(clinic:, by: owner)
      invitation
      login_as(owner)
      delete "/account/clinics/#{clinic.id}/admins/#{admin_seat.id}"

      expect(kept.reload).to be_open
      login_as(stranger)
      post "/account/clinic-invitations/#{kept.token}"
      expect(ClinicAdmin.active.exists?(clinic:, user: stranger)).to be(true)
    end

    it 'lets only the named @username accept an invitation for them' do
      named = ClinicAdminInvitation.issue!(clinic:, by: owner, telegram_username: 'erlan_dent')
      login_as(former)

      expect { post "/account/clinic-invitations/#{named.token}" }.not_to change(ClinicAdmin.active, :count)
      get "/account/clinic-invitations/#{named.token}"
      expect(response.body).to include('для другого аккаунта Telegram')

      login_as(stranger)
      post "/account/clinic-invitations/#{named.token}"
      expect(ClinicAdmin.active.exists?(clinic:, user: stranger)).to be(true)
    end

    it 'does nothing with a made-up token' do
      login_as(stranger)

      expect { post '/account/clinic-invitations/not-a-real-token' }.not_to change(ClinicAdmin, :count)
      get '/account/clinic-invitations/not-a-real-token'
      expect(response.body).to include('Приглашение не найдено')
    end

    it 'closes an invitation for a @username when that person declines' do
      named = ClinicAdminInvitation.issue!(clinic:, by: owner, telegram_username: 'erlan_dent')
      login_as(stranger)

      delete "/account/clinic-invitations/#{named.token}"

      expect(named.reload.revoked_by).to eq(stranger)
      expect(ClinicAdmin.active.exists?(clinic:, user: stranger)).to be(false)
    end
  end

  describe 'revoking an invitation' do
    let!(:invitation) { ClinicAdminInvitation.issue!(clinic:, by: owner) }

    it 'is for the clinic’s owners and admins, and records who did it' do
      login_as(admin)

      delete "/account/clinics/#{clinic.id}/admin_invitations/#{invitation.id}"

      expect(invitation.reload).to have_attributes(revoked_by: admin)
      login_as(stranger)
      post "/account/clinic-invitations/#{invitation.token}"
      expect(ClinicAdmin.active.exists?(clinic:, user: stranger)).to be(false)
    end

    it 'refuses a stranger and a removed admin' do
      [stranger, former].each do |user|
        login_as(user)
        delete "/account/clinics/#{clinic.id}/admin_invitations/#{invitation.id}"
        expect(invitation.reload.revoked_at).to be_nil
      end
    end
  end

  describe 'taking an admin off' do
    it 'lets an owner remove an admin, recording who and when, and the admin loses the clinic' do
      login_as(owner)

      delete "/account/clinics/#{clinic.id}/admins/#{admin_seat.id}"

      expect(admin_seat.reload).to have_attributes(status: 'removed', removed_by: owner)
      expect(admin_seat.removed_at).to be_present

      login_as(admin)
      get "/account/clinics/#{clinic.id}"
      expect(response).to redirect_to('/account/clinics')
      patch "/account/clinics/#{clinic.id}",
            params: { clinic: { name: 'Захват', city: 'Алматы', address: 'x', phone: '+77030000799', email: 'x@example.com' } }
      expect(clinic.reload.name).to eq('Smile City')
    end

    it 'refuses an admin removing another admin or the owner' do
      other = ClinicAdmin.create!(clinic:, user: stranger, role: :admin, status: :active)
      login_as(admin)

      delete "/account/clinics/#{clinic.id}/admins/#{other.id}"
      delete "/account/clinics/#{clinic.id}/admins/#{owner_seat.id}"

      expect([other.reload, owner_seat.reload].map(&:status)).to all(eq('active'))
      expect(flash[:alert]).to eq('Это может сделать только владелец клиники.')
    end

    it 'lets an admin leave' do
      login_as(admin)

      delete "/account/clinics/#{clinic.id}/admins/#{admin_seat.id}"

      expect(response).to redirect_to('/account/clinics')
      expect(admin_seat.reload).to have_attributes(status: 'removed', removed_by: admin)
    end

    it 'keeps the last owner, who is told why' do
      login_as(owner)

      delete "/account/clinics/#{clinic.id}/admins/#{owner_seat.id}"

      expect(owner_seat.reload).to be_active
      expect(flash[:alert]).to include('единственный владелец')
    end

    it 'refuses a removed admin and a stranger' do
      [former, stranger].each do |user|
        login_as(user)
        delete "/account/clinics/#{clinic.id}/admins/#{admin_seat.id}"
        expect(admin_seat.reload).to be_active
      end
    end
  end

  describe 'making an admin an owner (handing the clinic over)' do
    it 'lets an owner do it, after which the first owner can leave' do
      login_as(owner)

      patch "/account/clinics/#{clinic.id}/admins/#{admin_seat.id}"
      expect(admin_seat.reload).to be_role_owner

      delete "/account/clinics/#{clinic.id}/admins/#{owner_seat.id}"
      expect(owner_seat.reload).to be_removed
    end

    it 'refuses an admin promoting themselves, a stranger and a removed admin' do
      [admin, stranger, former].each do |user|
        login_as(user)
        patch "/account/clinics/#{clinic.id}/admins/#{admin_seat.id}"
        expect(admin_seat.reload).to be_role_admin
      end
    end
  end

  describe 'a removed admin everywhere else' do
    it 'has no clinic in the cabinet, the menu, the inbox or the app' do
      login_as(former)

      get '/account/clinics'
      expect(response.body).not_to include('Smile City')
      get '/account'
      expect(response.body).not_to include('href="/account/clinics"')
      get '/account/inbox'
      expect(response).to redirect_to('/account')

      result = graphql_request(query: '{ currentUser { managedClinics { id } } }')
      expect(result.dig('data', 'currentUser', 'managedClinics')).to eq([])
    end

    it 'cannot change the clinic through the app' do
      login_as(former)

      input = { id: clinic.id, name: 'Захват', city: 'Алматы', address: 'x', phone: '+77030000799', email: 'x@example.com' }
      result = graphql_request(query: <<~GRAPHQL, variables: { input: })
        mutation UpdateClinic($input: UpdateClinicInput!) { updateClinic(input: $input) { errors { code } } }
      GRAPHQL

      expect(result.dig('data', 'updateClinic', 'errors', 0, 'code')).to eq('CLINIC_ACCESS_DENIED')
      expect(clinic.reload.name).to eq('Smile City')
    end

    it 'cannot change prices or the team' do
      variant = ServiceVariant.create!(service: Service.create!(name: 'Имплант', slug: 'implant', category: 'surgery'), name: 'A',
                                       position: 1)
      dentist = DentistProfile.create!(user: person('Врач', 720_020), status: :approved)
      membership = ClinicMembership.create!(clinic:, dentist_profile: dentist, status: :active)
      login_as(former)

      expect do
        post "/account/clinics/#{clinic.id}/prices", params: { clinic_service: { service_variant_id: variant.id, price_from: '1000' } }
      end
        .not_to change(ClinicService, :count)
      expect { delete "/account/memberships/#{membership.id}" }.not_to change(ClinicMembership, :count)
    end
  end

  it 'shows owners and admins their roles, and only the buttons they may use' do
    login_as(admin)

    get "/account/clinics/#{clinic.id}"

    page = response.parsed_body
    expect(page.at_css("[data-admin='#{owner_seat.id}']").text).to include('Владелец')
    expect(page.at_css("[data-admin='#{admin_seat.id}']").text).to include('Администратор', 'Выйти из клиники')
    expect(page.at_css("[data-admin='#{owner_seat.id}'] form")).to be_nil

    get "/kk/account/clinics/#{clinic.id}"
    expect(response.body).to include('Әкімшілер', 'Иесі')
  end
end
