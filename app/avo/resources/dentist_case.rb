class Avo::Resources::DentistCase < Avo::BaseResource
  self.title = :title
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
    field :dentist_profile_id, as: :text
    field :title, as: :text
    field :description, as: :textarea
    field :service, as: :belongs_to
    field :procedure_type, as: :text
    field :visits_count, as: :number
    field :price_from, as: :number
    field :price_to, as: :number
    field :consent_confirmed_at, as: :date_time
    field :status, as: :select, enum: ::DentistCase.statuses
    field :reviewed_at, as: :date_time
    field :reviewed_by_id, as: :text
    field :views_count, as: :number
    field :completed_at, as: :date_time
    field :photos, as: :has_many
    field :reports, as: :has_many
    field :dentist_profile, as: :belongs_to
    field :reviewed_by, as: :belongs_to
  end

  def actions
    action Avo::Actions::Review
  end
end
