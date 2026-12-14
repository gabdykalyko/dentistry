# frozen_string_literal: true

# The funnel steps that happen in a browser or the app with no request of
# their own: "a free time was tapped" (the site's booking dialog opens without
# leaving the page) and "WhatsApp was opened" (the link leaves the site).
# Everything else is tracked where it happens on the server.
#
# Anyone can post here, so it takes only the events listed, no properties,
# and a bounded number per address. A forged event inflates a count; it cannot
# carry anything in.
class EventsController < ApplicationController
  CLIENT_EVENTS = %w[slot_opened whatsapp_opened].freeze

  skip_forgery_protection
  rate_limit to: 60, within: 1.minute, with: -> { head :too_many_requests }

  def create
    return head :unprocessable_content unless CLIENT_EVENTS.include?(params[:name])

    track_event(params[:name])
    head :no_content
  end
end
