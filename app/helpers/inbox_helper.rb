# frozen_string_literal: true

# The inbox's request statuses, as the app shows them.
module InboxHelper
  STATUS_TONES = { 'pending' => :wait, 'confirmed' => :ok, 'completed' => :off, 'rejected' => :off, 'cancelled' => :off,
                   'no_show' => :bad }.freeze

  def request_status_badge(request)
    render 'cabinet/badge', label: t("inbox.status.#{request.status}"), tone: STATUS_TONES.fetch(request.status, :off)
  end

  # «Лечение каналов, 1 ч 30 мин», only what is known and unusual.
  def visit_service_line(request)
    length = calendar_length(request.duration_minutes) if request.duration_minutes != Appointment::DEFAULT_MINUTES
    [request.service&.title, length].compact.join(', ').presence
  end

  # The answers a manager can give now, the main one first.
  def request_actions(request)
    Appointments::Services::StatusChange.next_for_manager(request)
  end
end
