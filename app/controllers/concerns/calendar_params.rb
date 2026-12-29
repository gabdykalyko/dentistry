# frozen_string_literal: true

# What the calendar's links and forms send: a clicked time, and a time chosen
# inside a free stretch.
module CalendarParams
  extend ActiveSupport::Concern

  # A free moment that was clicked: whose and when. Without a time it is asked
  # for in the form. `until`: where the free stretch ends, in minutes since
  # midnight, when the whole of it was tapped (a phone's list) and the start is
  # still to be chosen inside it.
  Spot = Data.define(:dentist, :at, :until) do
    def initialize(dentist:, at:, until: nil) = super
    def from = (at.hour * 60) + at.min
    def stretch? = self.until.present? && self.until - from > Appointment::DEFAULT_MINUTES
  end

  included { before_action :plain_params_only }

  private

  # A wall clock time in Almaty, not before today.
  def asked_time
    time = Time.zone.strptime(params[:at].to_s, '%Y-%m-%dT%H:%M')
    time if time >= Time.current.beginning_of_day
  rescue ArgumentError
    nil
  end

  # The start chosen inside the stretch, else the time that was clicked.
  def chosen_start
    start = minutes_param(:start)
    start && asked_time ? asked_time.beginning_of_day + start.minutes : asked_time
  end

  def minutes_param(name)
    minutes = Integer(params[name].to_s, 10, exception: false)
    minutes if minutes&.between?(0, 24 * 60)
  end

  # Everything here is a word, a date or a number: `to[]=…` or a zero byte did
  # not come from our forms and is as good as not sent.
  def plain_params_only
    params.each_pair.to_a.each do |name, value|
      params.delete(name) unless value.is_a?(String) && value.valid_encoding? && value.exclude?("\0")
    end
  end
end
