# frozen_string_literal: true

# The inbox's request statuses, as the app shows them.
module InboxHelper
  STATUS_TONES = { 'pending' => :wait, 'confirmed' => :ok, 'completed' => :off, 'rejected' => :off, 'cancelled' => :off }.freeze

  def request_status_badge(request)
    render 'cabinet/badge', label: t("inbox.status.#{request.status}"), tone: STATUS_TONES.fetch(request.status, :off)
  end

  # The answers a manager can give now, the main one first.
  def request_actions(request)
    Appointments::Services::StatusChange.next_for_manager(request.status)
  end
end
