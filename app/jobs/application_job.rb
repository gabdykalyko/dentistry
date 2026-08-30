# frozen_string_literal: true

class ApplicationJob < ActiveJob::Base
  # A record deleted between enqueueing and running is not an error worth
  # waking anyone for: the work it described no longer needs doing.
  discard_on ActiveJob::DeserializationError
end
