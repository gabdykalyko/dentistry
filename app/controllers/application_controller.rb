# frozen_string_literal: true

class ApplicationController < ActionController::Base
  layout 'public'

  private

  # Query parameters are refinements, not pages: they never belong in a
  # canonical URL.
  def canonical_url
    request.original_url.split('?').first
  end
end
