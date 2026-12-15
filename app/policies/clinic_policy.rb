# frozen_string_literal: true

# Who may do what to a clinic (docs/decisions.md, «Права на клинику»). Every
# clinic action on the site and in the app asks here, through
# User#can_manage_clinic? or directly:
#
# - an owner or an admin (an active ClinicAdmin) runs the clinic: its card,
#   prices, team, requests, and inviting more admins;
# - only an owner takes an admin off or makes an admin an owner;
# - an admin may leave; an owner may leave only while another owner stays;
# - nobody takes an owner off but themselves.
#
# A removed or never-accepted admin is nobody here.
class ClinicPolicy
  def initialize(user, clinic)
    @user = user
    @clinic = clinic
  end

  def manage?
    seat.present?
  end

  def owner?
    seat&.role_owner? || false
  end

  alias invite_admin? manage?

  def revoke_invitation?(invitation)
    manage? && invitation.clinic_id == clinic.id && invitation.open?
  end

  def remove_admin?(admin)
    return false unless manage? && admin.clinic_id == clinic.id && admin.active?
    return admin.user_id == user.id && clinic.clinic_admins.owners.where.not(id: admin.id).exists? if admin.role_owner?

    owner? || admin.user_id == user.id
  end

  def make_owner?(admin)
    owner? && admin.clinic_id == clinic.id && admin.active? && admin.role_admin?
  end

  private

  attr_reader :user, :clinic

  # The person's live seat at this clinic, if any.
  def seat
    return nil if user.nil? || clinic.nil?
    return @seat if defined?(@seat)

    @seat = ClinicAdmin.active.find_by(clinic_id: clinic.id, user_id: user.id)
  end
end
