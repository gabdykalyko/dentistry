# frozen_string_literal: true

require 'rails_helper'

# The stylesheet has to be a link in the head. Bundled through JavaScript it
# arrives only after the script does, and since the HTML is meaningful now, that
# gap shows the whole page unstyled on every load.
RSpec.describe 'Stylesheet delivery', type: :request do
  it 'links the stylesheet on a public page' do
    get '/dentists/almaty'

    expect(response.body).to match(/<link rel="stylesheet"[^>]*application[-.\w]*\.css/)
  end

  it 'links the stylesheet on the account shell too' do
    get '/account'

    expect(response.body).to match(/<link rel="stylesheet"[^>]*application[-.\w]*\.css/)
  end

  it 'puts the stylesheet before the scripts' do
    get '/'

    stylesheet_at = response.body.index('rel="stylesheet"')
    script_at = response.body.index('<script')

    expect(stylesheet_at).to be < script_at
  end
end
