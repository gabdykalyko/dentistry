# frozen_string_literal: true

class Avo::Resources::ClinicAdmin < Avo::BaseResource
  self.icon = 'tabler/outline/user-shield'
  # self.icon = "tabler/outline/users"
  # self.avatar = {
  #   source: :avatar
  # }
  # self.includes = []
  # self.attachments = []
  # self.search = {
  #   query: -> { query.ransack(id_eq: q, m: "or").result(distinct: false) }
  # }

  # Who runs a clinic is ClinicPolicy's business, and an invitation's: a
  # moderator writing a seat by hand would give anyone (themselves included) a
  # clinic's patients' requests. Moderators see the seats; only an admin may
  # change one, and putting people in goes through «Добавить сотрудника».
  ADMIN_ONLY = -> { !current_user&.admin? }

  def fields
    # field :avatar, as: :avatar
    field :role, as: :select, options: Avo::Labels.options(:clinic_admin, :role), disabled: ADMIN_ONLY
    field :status, as: :select, options: Avo::Labels.options(:clinic_admin, :status), disabled: ADMIN_ONLY
    field :invited_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', disabled: ADMIN_ONLY
    field :accepted_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', disabled: ADMIN_ONLY
    field :clinic, as: :belongs_to, disabled: ADMIN_ONLY
    field :user, as: :belongs_to, disabled: ADMIN_ONLY
    field :invited_by, as: :belongs_to, disabled: ADMIN_ONLY
    field :removed_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', readonly: true
    field :removed_by, as: :belongs_to, readonly: true
  end
end
