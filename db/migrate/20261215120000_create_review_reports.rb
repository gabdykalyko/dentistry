# frozen_string_literal: true

# A complaint about a published review (App Store 1.2: content people write
# must be reportable). Anyone can file one, signed in or not, on the site and
# in the app. Nothing is hidden by a report: a moderator decides.
class CreateReviewReports < ActiveRecord::Migration[8.1]
  def change
    create_table :review_reports, id: :uuid do |t|
      t.references :review, type: :uuid, null: false, foreign_key: true
      t.references :reporter, type: :uuid, foreign_key: { to_table: :users }
      t.string :reason, null: false
      t.text :comment
      t.string :status, null: false, default: 'open'
      t.datetime :resolved_at
      t.references :resolved_by, type: :uuid, foreign_key: { to_table: :users }
      t.timestamps
    end
    add_index :review_reports, :status
  end
end
