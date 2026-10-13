# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Where codes arrive', type: :request do
  it 'tells the islands the channel' do
    get '/'
    expect(response.body).to include('<meta name="code-channel" content="sms">')

    use_telegram
    get '/'
    expect(response.body).to include('<meta name="code-channel" content="telegram">')
  end

  it 'answers the code request with CODE_DELIVERY_FAILED when the number has no Telegram' do
    use_telegram(refuse: 'PHONE_NUMBER_NOT_FOUND')

    graphql_request(query: <<~GRAPHQL, variables: { input: { phone: '+77011234567' } })
      mutation($input: RequestPhoneVerificationInput!) {
        requestPhoneVerification(input: $input) { success errors { code } }
      }
    GRAPHQL

    expect(response.parsed_body.dig('data', 'requestPhoneVerification', 'errors')).to eq([{ 'code' => 'CODE_DELIVERY_FAILED' }])
  end
end
