# frozen_string_literal: true

module ReviewsHelper
  # Russian plural forms used to be hand-rolled here. rails-i18n knows the rule
  # for both languages the site speaks, so the count is now a translation like
  # everything else.
  def review_count(count)
    t('reviews.count', count: count)
  end

  def review_stars(rating)
    ('★' * rating) + ('☆' * (Review::RATING_RANGE.max - rating))
  end
end
