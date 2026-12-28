# frozen_string_literal: true

# A sum of money as a person types it: «18 000», «18000 ₸», «18000.00»,
# «18,000». Anything else (a range, a word, a minus, kopecks, a number no
# dentist charges) is :invalid and nothing is guessed.
module TengeAmount
  MAX = 10_000_000
  CURRENCY = /\s*(₸|тг\.?|теңге|тенге)\z/i
  NUMBER = /\A(\d{1,3}(?:[ .,]\d{3})+|\d+)(?:[.,]0{1,2})?\z/

  # nil for nothing typed.
  def self.parse(value)
    text = value.to_s.tr("\u00a0\u202f", '  ').strip.sub(CURRENCY, '')
    return nil if text.empty?

    whole = text[NUMBER, 1]
    amount = whole&.delete('^0-9')&.to_i
    amount && amount <= MAX ? amount : :invalid
  end
end
