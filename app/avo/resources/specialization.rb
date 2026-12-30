# frozen_string_literal: true

class Avo::Resources::Specialization < Avo::BaseResource
  self.icon = 'tabler/outline/certificate'
  # The model's to_param is its slug (Sluggable), so Avo's own URLs carry the
  # slug; without this the record is looked up by id and every save is a 404.
  self.find_record_method = lambda {
    id.is_a?(Array) ? query.where(slug: id) : query.find_by(slug: id) || query.find(id)
  }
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
    field :name_kk, as: :text
    field :category, as: :text
    field :slug, as: :text
    field :dentist_specializations, as: :has_many
    field :dentist_profiles, as: :has_many, through: :dentist_specializations
  end
end
