# frozen_string_literal: true

# Hands a message to the SMS provider, off the request.
#
# The send used to happen inside the mutation, which meant a provider having a
# slow afternoon made every booking slow — and a provider having an outage made
# every booking fail, for a message the patient could have waited a few seconds
# longer for.
#
# On the payload: the message carries the one-time code in clear text, while
# `phone_verifications` deliberately stores only a digest of it. That asymmetry
# is on purpose and it is bounded on both ends — the queue row is deleted when
# the job succeeds (config/initializers/solid_queue.rb turns off the default
# day-long retention) and the code stops working after
# `PhoneVerification::CODE_TTL` either way. What the digest protects against is
# a dump of a table that keeps codes for as long as the phone exists; this one
# keeps them for about a second.
class SmsDeliveryJob < ApplicationJob
  queue_as :default

  # Worth retrying — providers time out and rate limit — but not for long. A
  # one-time code is useless once it expires, so a message that finally lands on
  # the fourth attempt is not a delivery, it is noise. Three tries fit inside
  # CODE_TTL; after that the job fails and the patient asks for a new code.
  retry_on StandardError, wait: :polynomially_longer, attempts: 3

  def perform(phone:, text:)
    Auth::Services::SmsDeliverer.deliver(phone: phone, text: text)
  end
end
