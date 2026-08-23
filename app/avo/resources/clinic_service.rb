class Avo::Resources::ClinicService < Avo::BaseResource
  self.title = -> { "#{record.clinic.name}: #{record.service.name}" }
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
    field :clinic_id, as: :text
    field :service_id, as: :text
    field :service_variant_id, as: :text
    field :price_from, as: :number
    field :price_to, as: :number
    field :notes, as: :textarea
    field :clinic, as: :belongs_to
    field :service, as: :belongs_to
    field :service_variant, as: :belongs_to
  end
end
