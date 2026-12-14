# frozen_string_literal: true

# The web build of the Expo app (public/app, see bin/build-app-web) names its
# scripts and assets by content hash, so a browser may keep them for a year:
# a new build has new names. Its page (AppShellController) is the one file that
# must always be asked for again, and it is not served from here.
class AppWebCache
  HASHED = %r{\A/app/(?:_expo|assets)/}
  CACHE_CONTROL = 'public, max-age=31536000, immutable'

  def initialize(app)
    @app = app
  end

  def call(env)
    status, headers, body = @app.call(env)
    headers['cache-control'] = CACHE_CONTROL if status == 200 && env['PATH_INFO'].match?(HASHED)
    [status, headers, body]
  end
end
