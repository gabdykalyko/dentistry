# frozen_string_literal: true

class CreateReviews < ActiveRecord::Migration[8.1]
  def change
    create_table :reviews, id: :uuid do |t|
      t.references :author, null: false, type: :uuid, foreign_key: { to_table: :users }
      # A review is earned by a visit: the appointment is both the entitlement
      # and the proof, which is what makes these reviews worth more than stars
      # from anyone who wanders past.
      t.references :appointment, null: false, type: :uuid, foreign_key: true, index: { unique: true }
      t.references :reviewable, null: false, type: :uuid, polymorphic: true

      t.integer :rating, null: false
      t.text :body

      # Reviews publish immediately; moderation is for taking abuse down, not
      # for letting honest ones through.
      t.string :status, null: false, default: 'approved'
      t.datetime :reviewed_at
      t.references :reviewed_by, type: :uuid, foreign_key: { to_table: :users }

      t.timestamps
    end

    add_index :reviews, %i[reviewable_type reviewable_id status]
    add_check_constraint :reviews, 'rating >= 1 AND rating <= 5', name: 'reviews_rating_range'

    # Cached so a list page can show and sort by rating without a join per row.
    add_column :dentist_profiles, :reviews_count, :integer, null: false, default: 0
    add_column :dentist_profiles, :rating_average, :decimal, precision: 3, scale: 2
    add_column :clinics, :reviews_count, :integer, null: false, default: 0
    add_column :clinics, :rating_average, :decimal, precision: 3, scale: 2

    add_index :dentist_profiles, :rating_average
    add_index :clinics, :rating_average
  end
end
