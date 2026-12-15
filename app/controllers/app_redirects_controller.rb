# frozen_string_literal: true

# /app was the Expo app's web build (ADR 0001). Since ADR 0002 every screen
# it had is a page of the site, and its addresses move there for good (301):
# links people were sent, bookmarks, the old menu. One row per screen; an
# address that matches none opens the cabinet. The language the build kept in
# ?lang= (or its cookie) becomes the site's /kk; any other query is kept.
#
# The same addresses stay claimed by the app (AppLinksController), so on a
# phone with the app they still open the app's screen and never come here.
class AppRedirectsController < ActionController::Base # rubocop:disable Rails/ApplicationController
  HOME = '/account'

  # App screen (under /app) => site page. `:name` in a target comes from the
  # screen's path or, when the path has none, from its query (the booking and
  # review screens take their ids there).
  ROUTES = {
    '' => HOME,
    'profile' => HOME,
    'login' => HOME,
    'visits' => '/visits',
    'inbox' => '/account/inbox',
    'request/:id' => '/account/inbox/:id',
    'doctor' => '/account/doctor',
    'schedule' => '/account/schedule',
    'clinics' => '/account/clinics',
    'clinics/new' => '/account/clinics/new',
    'clinics/:id' => '/account/clinics/:id',
    'cases/new' => '/account/cases/new',
    'dentist/:id' => '/dentist/:id',
    'book' => '/dentist/:dentistId',
    'review' => '/appointments/:appointmentId/review/new'
  }.freeze

  # The app's query names the site spells differently, and the ones that were
  # only labels for the screen (the site reads the names from the record).
  RENAMED = { 'clinicId' => 'clinic_id' }.freeze
  DROPPED = %w[lang dentistName clinicName].freeze
  ID = /\A[\w-]{1,64}\z/
  LOCALE_COOKIE = :app_locale

  def show
    query = request.query_parameters.except(*DROPPED)
    path = site_path(params[:path].to_s.delete_suffix('/'), query) || HOME
    path = "/kk#{path}" if kazakh?
    query = query.transform_keys { |key| RENAMED.fetch(key, key) }
    redirect_to [path, query.to_query.presence].compact.join('?'), status: :moved_permanently
  end

  private

  def site_path(screen, query)
    ROUTES.each do |pattern, target|
      values = match(pattern, screen) or next
      return fill(target, values, query)
    end
    nil
  end

  # The path's own `:name` values when `screen` has the pattern's shape.
  def match(pattern, screen)
    parts = pattern.split('/')
    values = screen.split('/')
    pairs = parts.zip(values)
    return unless parts.size == values.size && pairs.all? { |part, value| fits?(part, value) }

    pairs.select { |part, _value| part.start_with?(':') }.to_h { |part, value| [part.delete_prefix(':'), value] }
  end

  def fits?(part, value)
    part.start_with?(':') ? value.to_s.match?(ID) : part == value.to_s
  end

  # The target with its `:name`s filled from the path, else taken out of the
  # query. A missing or odd id leaves the row unmatched.
  def fill(target, values, query)
    target.gsub(/:(\w+)/) do
      name = Regexp.last_match(1)
      value = values.fetch(name) { query.delete(name) }
      return nil unless value.is_a?(String) && value.match?(ID)

      value
    end
  end

  def kazakh?
    params[:lang].presence ? params[:lang] == 'kk' : cookies[LOCALE_COOKIE] == 'kk'
  end
end
