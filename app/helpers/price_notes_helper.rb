# frozen_string_literal: true

# A clinic's note beside a price. It is narrow on a phone, so a sum must not
# break in the middle: «15 000 ₸» moves to the next line whole.
module PriceNotesHelper
  def price_note(note)
    note.to_s.gsub(/(?<=\d) (?=\d{3}|₸)/, "\u00A0")
  end
end
