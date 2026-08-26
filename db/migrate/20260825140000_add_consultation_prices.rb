# frozen_string_literal: true

class AddConsultationPrices < ActiveRecord::Migration[8.1]
  def change
    # The price of a visit to this dentist at this clinic: the same dentist can
    # cost differently in two clinics, which is why it belongs on the membership
    # rather than on either side of it.
    add_column :clinic_memberships, :consultation_price, :integer

    # Cached cheapest active price, so a list page can show "от N ₸" and sort by
    # it without an aggregate join per row.
    add_column :dentist_profiles, :consultation_price_from, :integer
    add_index :dentist_profiles, :consultation_price_from
  end
end
