# frozen_string_literal: true

module ReviewsHelper
  def pluralize_reviews(count)
    form =
      if count % 10 == 1 && count % 100 != 11
        'отзыв'
      elsif [2, 3, 4].include?(count % 10) && [12, 13, 14].exclude?(count % 100)
        'отзыва'
      else
        'отзывов'
      end

    "#{count} #{form}"
  end

  def review_stars(rating)
    ('★' * rating) + ('☆' * (Review::RATING_RANGE.max - rating))
  end
end
