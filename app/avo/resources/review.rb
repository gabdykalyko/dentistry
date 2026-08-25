class Avo::Resources::Review < Avo::BaseResource
  self.title = -> { "#{record.rating}★ #{record.author.full_name}" }
  self.icon = "tabler/outline/star"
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
    field :reviewable_type, as: :text
    field :rating, as: :number
    field :body, as: :textarea
    field :status, as: :select, enum: ::Review.statuses
    field :reviewed_at, as: :date_time
    field :author, as: :belongs_to
    field :appointment, as: :belongs_to
    field :reviewable, as: :belongs_to, polymorphic_as: :reviewable, types: [DentistProfile, Clinic]
    field :reviewed_by, as: :belongs_to
  end

  # Same action the profiles and clinics use: reviews publish immediately, so
  # this is for taking abuse down rather than for letting honest ones through.
  def actions
    action Avo::Actions::Review
  end
end
