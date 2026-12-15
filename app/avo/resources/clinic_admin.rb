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

  def fields
    # field :avatar, as: :avatar
    field :role, as: :select, options: Avo::Labels.options(:clinic_admin, :role)
    field :status, as: :select, options: Avo::Labels.options(:clinic_admin, :status)
    field :invited_at, as: :date_time, format: 'dd.LL.yyyy HH:mm'
    field :accepted_at, as: :date_time, format: 'dd.LL.yyyy HH:mm'
    field :clinic, as: :belongs_to
    field :user, as: :belongs_to
    field :invited_by, as: :belongs_to
    field :removed_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', readonly: true
    field :removed_by, as: :belongs_to, readonly: true
  end
end
