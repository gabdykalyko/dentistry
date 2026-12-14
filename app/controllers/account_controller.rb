# frozen_string_literal: true

# The only surface still rendered by React: everything here is behind a login,
# so nothing needs to be in the HTML and no crawler should look.
class AccountController < ApplicationController
  layout 'application'

  def show
    return signed_out unless current_user

    @page = PageMetadata.build(
      heading: 'Личный кабинет',
      description: 'Личный раздел.',
      canonical: canonical_url,
      noindex: true
    )
  end

  private

  # Nobody signed in: not the React shell's dead end ("Аккаунт недоступен"),
  # but a page of the site with its header and the one way in.
  def signed_out
    @page = PageMetadata.build(heading: t('account.signed_out.heading'), description: t('account.signed_out.lead'),
                               canonical: canonical_url, noindex: true)
    render :signed_out, layout: 'public'
  end
end
