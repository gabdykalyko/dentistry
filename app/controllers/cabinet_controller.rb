# frozen_string_literal: true

# A page of the signed-in part of the site (ADR 0002): visits, the profile,
# the doctor's and the clinic's pages. Server-rendered like the rest of the
# site, in the cabinet layout (a menu on a computer, the tab bar on a phone),
# and never indexed or cached by anyone but the person's own browser.
class CabinetController < ApplicationController
  layout 'cabinet'

  before_action :keep_private
  before_action { current_user&.remember_locale!(I18n.locale) }

  private

  def keep_private
    response.headers['Cache-Control'] = 'private, no-store'
    response.headers['X-Robots-Tag'] = 'noindex, nofollow'
  end

  def cabinet_page(heading)
    @page = PageMetadata.build(heading:, description: heading, canonical: canonical_url, noindex: true)
  end
end
