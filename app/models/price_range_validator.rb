# frozen_string_literal: true

# «от 30 000 до 20 000» is a typo, not a price.
class PriceRangeValidator < ActiveModel::Validator
  def validate(record)
    return unless record.price_from && record.price_to && record.price_to < record.price_from

    record.errors.add(:price_to, :below_price_from)
  end
end
