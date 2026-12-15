# frozen_string_literal: true

# A person who runs a clinic on the site (docs/decisions.md, «Права на
# клинику»). An owner registered it or was made one by another owner: nobody
# else can take them off, and a clinic always keeps at least one. An admin
# came through an owner's or admin's invitation (ClinicAdminInvitation) and
# can be taken off. A removed row stays, with who removed them and when; the
# granting side is `invited_by` and `accepted_at`. The rules are in
# Clinics::Services::AdminRights, the checks in ClinicPolicy.
class ClinicAdmin < ApplicationRecord
  belongs_to :clinic
  belongs_to :user
  belongs_to :invited_by, class_name: 'User', optional: true
  belongs_to :removed_by, class_name: 'User', optional: true

  enum :status, { pending: 'pending', active: 'active', removed: 'removed' }
  enum :role, { owner: 'owner', admin: 'admin' }, prefix: :role

  validates :user_id, uniqueness: { scope: :clinic_id, conditions: -> { where.not(status: :removed) } }, unless: :removed?

  scope :active, -> { where(status: :active) }
  scope :pending, -> { where(status: :pending) }
  scope :owners, -> { active.where(role: :owner) }

  def accept!
    update!(status: :active, accepted_at: Time.current)
  end
end
