# frozen_string_literal: true

# The only surface still rendered by React: everything here is behind a login,
# so nothing needs to be in the HTML and no crawler should look.
class AccountController < ApplicationController
  layout 'application'

  def show
    @page = PageMetadata.build(
      heading: 'Личный кабинет',
      description: 'Личный раздел.',
      canonical: canonical_url,
      noindex: true
    )
  end
end
