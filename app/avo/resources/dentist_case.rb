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
    field :procedure_type, as: :text
    field :status, as: :select, enum: ::DentistCase.statuses
    field :reviewed_at, as: :date_time
    field :reviewed_by_id, as: :text
    field :views_count, as: :number
    field :completed_at, as: :date_time
    field :photos, as: :files
    field :dentist_profile, as: :belongs_to
    field :reviewed_by, as: :belongs_to
  end

  def actions
    action Avo::Actions::Review
  end
end
