# frozen_string_literal: true

require 'rails_helper'

# Who may do what to a clinic: every clinic action on the site and in the app
# asks ClinicPolicy (docs/decisions.md, «Права на клинику»).
# rubocop:disable-next RSpec/MultipleMemoizedHelpers -- the cast of one clinic: owner, admin, removed, pending, stranger
RSpec.describe ClinicPolicy do
  def person(name, telegram_id) = User.create!(first_name: name, telegram_id:, password: 'password123')

  let(:clinic) do
    Clinic.create!(name: 'Smile City', city: 'Алматы', address: 'Абая 10', phone: '+77030000710', email: 'policy@example.com')
  end
  let(:other_clinic) do
    Clinic.create!(name: 'Other', city: 'Алматы', address: 'Абая 11', phone: '+77030000711', email: 'policy2@example.com')
  end
  let(:owner_user) { person('Владелец', 710_001) }
  let(:admin_user) { person('Админ', 710_002) }
  let(:stranger) { person('Чужой', 710_003) }
  let(:removed_user) { person('Бывший', 710_004) }
  let(:pending_user) { person('Ждёт', 710_005) }
  let!(:owner) { ClinicAdmin.create!(clinic:, user: owner_user, role: :owner, status: :active) }
  let!(:admin) { ClinicAdmin.create!(clinic:, user: admin_user, role: :admin, status: :active) }

  before do
    ClinicAdmin.create!(clinic:, user: removed_user, role: :admin, status: :removed, removed_at: 1.day.ago, removed_by: owner_user)
    ClinicAdmin.create!(clinic:, user: pending_user, role: :admin, status: :pending)
  end

  def policy(user, target = clinic) = described_class.new(user, target)

  describe '#manage? (card, prices, team, requests, inviting admins)' do
    it 'allows owners and admins of this clinic' do
      expect(policy(owner_user).manage?).to be(true)
      expect(policy(admin_user).invite_admin?).to be(true)
    end

    it 'refuses strangers, removed and never-accepted admins, admins of another clinic and nobody' do
      expect([stranger, removed_user, pending_user, nil].map { |user| policy(user).manage? }).to all(be(false))
      expect(policy(owner_user, other_clinic).manage?).to be(false)
      expect(policy(owner_user, nil).manage?).to be(false)
    end
  end

  describe '#remove_admin?' do
    it 'lets an owner take an admin off, and an admin leave' do
      expect(policy(owner_user).remove_admin?(admin)).to be(true)
      expect(policy(admin_user).remove_admin?(admin)).to be(true)
    end

    it 'never lets an admin take off an owner or another admin' do
      another = ClinicAdmin.create!(clinic:, user: person('Второй', 710_006), role: :admin, status: :active)

      expect(policy(admin_user).remove_admin?(owner)).to be(false)
      expect(policy(admin_user).remove_admin?(another)).to be(false)
    end

    it 'keeps the last owner: they cannot leave until there is another' do
      expect(policy(owner_user).remove_admin?(owner)).to be(false)

      admin.update!(role: :owner)
      expect(policy(owner_user).remove_admin?(owner)).to be(true)
    end

    it 'lets no owner take another owner off' do
      admin.update!(role: :owner)

      expect(policy(owner_user).remove_admin?(admin)).to be(false)
    end

    it 'refuses outsiders and seats of another clinic' do
      elsewhere = ClinicAdmin.create!(clinic: other_clinic, user: stranger, role: :admin, status: :active)

      expect(policy(removed_user).remove_admin?(admin)).to be(false)
      expect(policy(stranger).remove_admin?(admin)).to be(false)
      expect(policy(owner_user).remove_admin?(elsewhere)).to be(false)
    end
  end

  describe '#make_owner?' do
    it 'is for owners, on an active admin of the same clinic' do
      expect(policy(owner_user).make_owner?(admin)).to be(true)
      expect(policy(admin_user).make_owner?(admin)).to be(false)
      expect(policy(owner_user).make_owner?(owner)).to be(false)
      expect(policy(stranger).make_owner?(admin)).to be(false)
    end
  end

  describe '#revoke_invitation?' do
    it 'is for owners and admins of the clinic, on an open invitation' do
      invitation = ClinicAdminInvitation.issue!(clinic:, by: owner_user)
      foreign = ClinicAdminInvitation.issue!(clinic: other_clinic, by: stranger)

      expect(policy(admin_user).revoke_invitation?(invitation)).to be(true)
      expect(policy(removed_user).revoke_invitation?(invitation)).to be(false)
      expect(policy(owner_user).revoke_invitation?(foreign)).to be(false)

      invitation.update!(revoked_at: Time.current)
      expect(policy(owner_user).revoke_invitation?(invitation)).to be(false)
    end
  end
end
