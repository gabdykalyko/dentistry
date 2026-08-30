# frozen_string_literal: true

module PricesHelper
  # One place for money, so prices read the same on a card, a profile and a
  # price list. Rails' default delimiter is a comma, which reads wrong here.
  def money(amount)
    return nil if amount.blank?

    # precision: 0 because tenge has no minor unit, and price columns are
    # decimals — without it a service price renders as "150 000.0 ₸".
    "#{number_with_precision(amount, precision: 0, delimiter: ' ')} ₸"
  end

  def price_range(from:, to:)
    return money(from) if to.blank? || from == to
    return t('prices.up_to', price: money(to)) if from.blank?

    "#{money(from)} — #{money(to)}"
  end
end
