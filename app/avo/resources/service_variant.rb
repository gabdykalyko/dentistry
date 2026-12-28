# frozen_string_literal: true

class Avo::Resources::ServiceVariant < Avo::BaseResource
  self.icon = 'tabler/outline/list'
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
    field :name, as: :text, help: '«Стандарт» — единственный вариант: на сайте не пишется.'
    field :name_kk, as: :text
    field :description, as: :textarea
    field :position, as: :number
    field :service, as: :belongs_to
  end
end
