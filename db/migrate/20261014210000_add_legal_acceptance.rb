# frozen_string_literal: true

# Proof of consent: when someone accepted the terms and the consent to
# processing, and which version of them (Legal::VERSION). The law asks for
# consent to be obtainable on demand, so "they clicked a button once" is not
# enough without the date and the text it referred to. And the clinic's
# medical licence, shown on its page.
class AddLegalAcceptance < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :terms_accepted_at, :datetime
    add_column :users, :terms_version, :string
    add_column :clinics, :license_number, :string
  end
end
