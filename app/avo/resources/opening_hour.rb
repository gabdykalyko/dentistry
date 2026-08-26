class Avo::Resources::OpeningHour < Avo::BaseResource
  self.title = -> { "#{record.clinic.name}: #{record.weekday_name} #{record.to_range_s}" }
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
    field :opens_at, as: :date_time
    field :closes_at, as: :date_time
    field :clinic, as: :belongs_to
  end
end
