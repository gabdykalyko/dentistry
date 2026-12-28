# frozen_string_literal: true

class ClinicService < ApplicationRecord
  belongs_to :clinic
  belongs_to :service
  belongs_to :service_variant, optional: true

  validates :clinic_id, uniqueness: { scope: %i[service_id service_variant_id] }
  validates :price_from, :price_to, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: TengeAmount::MAX },
                                    allow_nil: true
  validates_with PriceRangeValidator
end
