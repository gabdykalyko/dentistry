# frozen_string_literal: true

class Avo::Resources::Service < Avo::BaseResource
  self.icon = 'tabler/outline/tool'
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
    field :category, as: :text
    field :description, as: :textarea
    field :slug, as: :text
    field :service_variants, as: :has_many
    field :clinic_services, as: :has_many
  end
end
