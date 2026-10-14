# frozen_string_literal: true

class Avo::Resources::OpeningHour < Avo::BaseResource
  self.icon = 'tabler/outline/clock-hour-9'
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
    # field :avatar, as: :avatar
    field :weekday, as: :select, options: WorkSchedule::WEEKDAY_NAMES.each_with_index.to_h
    field :opens_at, as: :time, format: 'HH:mm', picker_format: 'H:i', timezone: 'UTC', time_24hr: true
    field :closes_at, as: :time, format: 'HH:mm', picker_format: 'H:i', timezone: 'UTC', time_24hr: true
    field :clinic, as: :belongs_to
  end
end
