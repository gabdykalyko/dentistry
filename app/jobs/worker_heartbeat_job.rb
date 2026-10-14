# frozen_string_literal: true

# "The worker is alive", every five minutes, to an outside checker.
#
# `/up` only proves the web process answers. The worker can be dead while the
# site looks fine — and then no one-time code goes out, nobody can book, and
# nothing anywhere turns red. So the worker pings a URL on a schedule
# (Solid Queue's recurring tasks, config/recurring.yml) and the checker raises
# the alarm when the pings stop: the silence is the signal. The ping is a bare
# GET with nothing in it, so the checker can live anywhere.
#
# Without HEARTBEAT_URL it does nothing, like everything else that waits for a
# deploy.
class WorkerHeartbeatJob < ApplicationJob
  queue_as :default

  # A missed ping is not worth retrying: the next one is five minutes away, and
  # a checker that is down must not fill the queue.
  discard_on StandardError

  def perform(http: method(:get))
    url = ENV.fetch('HEARTBEAT_URL', nil).presence
    return unless url

    http.call(url)
  end

  private

  def get(url)
    uri = URI(url)
    Net::HTTP.start(uri.hostname, uri.port, use_ssl: uri.scheme == 'https', open_timeout: 5, read_timeout: 5) do |client|
      client.get(uri.request_uri)
    end
  end
end
