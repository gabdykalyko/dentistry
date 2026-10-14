# frozen_string_literal: true

class Avo::Resources::Specialization < Avo::BaseResource
  self.icon = 'tabler/outline/certificate'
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
    field :slug, as: :text
    field :dentist_specializations, as: :has_many
    field :dentist_profiles, as: :has_many, through: :dentist_specializations
  end
end
