# frozen_string_literal: true

class ApplicationController < ActionController::Base
  layout 'public'

  private

  # Query parameters are refinements, not pages, so they stay out of the
  # canonical URL — except the page number, which really is a different page.
  def canonical_url
    base = request.original_url.split('?').first
    page = params[:page].to_i

    page > 1 ? "#{base}?page=#{page}" : base
  end
end
