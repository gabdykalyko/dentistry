class Avo::Resources::ServiceVariant < Avo::BaseResource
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
    field :id, as: :id
    # field :avatar, as: :avatar
    field :service_id, as: :text
    field :name, as: :text
    field :description, as: :textarea
    field :position, as: :number
    field :service, as: :belongs_to
  end
end
