# frozen_string_literal: true

class Avo::Resources::ClinicMembership < Avo::BaseResource
  self.icon = 'tabler/outline/link'
  self.title = -> { "#{record.dentist_profile.user.full_name} @ #{record.clinic.name}" }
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
    field :consultation_price, as: :number, name: 'Цена приёма, ₸'
    field :status, as: :select, options: Avo::Labels.options(:clinic_membership, :status)
    field :confirmed_by_clinic_at, as: :date_time, format: 'dd.LL.yyyy HH:mm'
    field :confirmed_by_dentist_at, as: :date_time, format: 'dd.LL.yyyy HH:mm'
    field :clinic, as: :belongs_to
    field :dentist_profile, as: :belongs_to
    field :clinic_branch, as: :belongs_to
  end
end
