# frozen_string_literal: true

# "Предложить врача или клинику". No account needed; rate-limited so the form
# cannot be used to flood the staff queue.
class SuggestionsController < ApplicationController
  rate_limit to: 5, within: 1.hour, only: :create, with: -> { redirect_to new_suggestion_path, alert: t('suggestions.too_many') }

  def new
    @suggestion = Suggestion.new(city: current_city_name)
    set_page
  end

  def create
    @suggestion = Suggestion.new(suggestion_params)
    set_page

    if @suggestion.save
      render :thanks
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def suggestion_params
    params.expect(suggestion: %i[dentist_name clinic_name city comment contact])
  end

  def set_page
    @page = PageMetadata.build(heading: t('suggestions.heading'), description: t('suggestions.lead'),
                               canonical: canonical_url, noindex: true)
  end
end
