# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'codeChannel query', type: :request do
  it 'tells an API client where codes arrive, without signing in' do
    expect(graphql_request(query: '{ codeChannel }').dig('data', 'codeChannel')).to eq('sms')

    use_telegram
    expect(graphql_request(query: '{ codeChannel }').dig('data', 'codeChannel')).to eq('telegram')
  end
end
