# frozen_string_literal: true

class Avo::Resources::ClinicBranch < Avo::BaseResource
  self.icon = 'tabler/outline/map-pin'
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
    field :name, as: :text
    field :address, as: :textarea
    field :city, as: :text
    field :phone, as: :text
    field :clinic, as: :belongs_to
    field :clinic_memberships, as: :has_many
    field :appointments, as: :has_many
  end
end
