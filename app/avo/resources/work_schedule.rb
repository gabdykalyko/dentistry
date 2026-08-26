class Avo::Resources::WorkSchedule < Avo::BaseResource
  self.title = -> { "#{WorkSchedule::WEEKDAY_NAMES[record.weekday]} #{record.to_range_s}" }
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
    field :weekday, as: :select, options: WorkSchedule::WEEKDAY_NAMES.each_with_index.to_h { |name, index| [index, name] }
    field :starts_at, as: :date_time
    field :ends_at, as: :date_time
    field :clinic_membership, as: :belongs_to
  end
end
