# frozen_string_literal: true

# The cache holds rate-limit counters (config/environments/test.rb): each
# example starts with none, so one example's requests never count in another.
# Controllers get their own store instance from the same config, hence both.
RSpec.configure do |config|
  config.before do
    Rails.cache.clear
    ActionController::Base.cache_store.clear
  end
end
