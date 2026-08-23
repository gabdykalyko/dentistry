class Avo::Resources::ClinicAdmin < Avo::BaseResource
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
    field :user_id, as: :text
    field :status, as: :select, enum: ::ClinicAdmin.statuses
    field :invited_by_id, as: :text
    field :invited_at, as: :date_time
    field :accepted_at, as: :date_time
    field :clinic, as: :belongs_to
    field :user, as: :belongs_to
    field :invited_by, as: :belongs_to
  end
end
