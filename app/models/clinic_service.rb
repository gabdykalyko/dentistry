# frozen_string_literal: true

class ClinicService < ApplicationRecord
  # The clinic's own remark beside a price: «под микроскопом +15 000 ₸».
  NOTE_MAX = 120

  belongs_to :clinic
  belongs_to :service
  belongs_to :service_variant, optional: true

  validates :clinic_id, uniqueness: { scope: %i[service_id service_variant_id] }
  validates :price_from, :price_to, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: TengeAmount::MAX },
                                    allow_nil: true
  validates_with PriceRangeValidator

  # One line. Checked only when it is written, so an older, longer one does not
  # stop a price from being saved.
  before_validation { self.notes = notes.to_s.squish.presence if notes_changed? }
  validates :notes, length: { maximum: NOTE_MAX }, if: :notes_changed?
end
