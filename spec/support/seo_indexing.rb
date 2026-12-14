# frozen_string_literal: true

# Tests run closed to search engines, like the beta (SEO_INDEXING unset). A
# spec about the launched site opts in with `indexing: true`.
RSpec.configure do |config|
  config.before(indexing: true) do
    allow(Rails.configuration.x).to receive_messages(indexing: true, noindex: false)
  end
end
