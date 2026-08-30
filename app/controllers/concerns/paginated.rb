# frozen_string_literal: true

# Small hand-rolled pagination: limit and offset, a page number from the query
# string, and enough information for the view to draw prev/next. No gem —
# nothing here needs one, and a dependency would bring its own templates and
# helpers to learn.
module Paginated
  extend ActiveSupport::Concern

  DEFAULT_PER_PAGE = 20

  private

  # Returns the page slice and sets @total_count/@page_number/@total_pages for
  # the view. The count is published rather than kept private because every
  # caller wants it: counting again in the controller means running the whole
  # filter — joins, ILIKE and all — a second time to learn what we just learnt.
  # A page beyond the end 404s rather than rendering empty: an infinite supply
  # of empty pages is crawl space we do not want to hand a search engine.
  def paginate(scope, per_page: DEFAULT_PER_PAGE)
    @total_count = scope.count(:all)
    @total_pages = [(@total_count.to_f / per_page).ceil, 1].max
    @page_number = requested_page

    raise ActiveRecord::RecordNotFound if @page_number > @total_pages && @total_count.positive?

    scope.limit(per_page).offset((@page_number - 1) * per_page)
  end

  def requested_page
    number = params[:page].to_i

    number.positive? ? number : 1
  end
end
