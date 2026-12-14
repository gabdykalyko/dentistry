# frozen_string_literal: true

# The two files that let a link to stomdoc.kz open the app instead of the
# browser: Apple's app site association and Android's asset links. Both are
# built from the environment, because the team id and the signing certificate
# exist only once the store accounts do. Without them the files 404 and links
# simply open the site.
#
# Claimed: the dentist profile (the one public page the app has a screen for)
# and everything under /app, the app's own web build, so a link to a request
# or the cabinet opens the same screen in the installed app. The web build's
# bundle is not a page and stays out. A link the app cannot show must stay in
# the browser, so nothing else is claimed.
class AppLinksController < ActionController::Base # rubocop:disable Rails/ApplicationController
  BUNDLE_ID = 'kz.dentistry.app'
  PATHS = ['/dentist/*', '/kk/dentist/*', '/app', '/app/*'].freeze
  # Files of the web build, never a screen. Apple reads the list in order, so
  # these come first.
  EXCLUDED = ['/app/_expo/*', '/app/assets/*'].freeze

  def apple
    team_id = ENV.fetch('APPLE_TEAM_ID', nil).presence
    return head :not_found unless team_id

    render json: {
      applinks: {
        details: [{ appIDs: ["#{team_id}.#{BUNDLE_ID}"], components: apple_components }]
      }
    }
  end

  def android
    fingerprints = ENV.fetch('ANDROID_CERT_SHA256', '').split(',').map(&:strip).compact_blank
    return head :not_found if fingerprints.empty?

    render json: [{
      relation: ['delegate_permission/common.handle_all_urls'],
      target: { namespace: 'android_app', package_name: BUNDLE_ID, sha256_cert_fingerprints: fingerprints }
    }]
  end

  private

  def apple_components
    EXCLUDED.map { |path| { '/': path, exclude: true } } + PATHS.map { |path| { '/': path } }
  end
end
