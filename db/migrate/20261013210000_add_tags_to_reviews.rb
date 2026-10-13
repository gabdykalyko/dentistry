# frozen_string_literal: true

# One number hides what a dental patient actually asks: did it hurt, did they
# explain, was the price the one quoted. A few fixed tags answer that, and are
# easier to give than a paragraph.
class AddTagsToReviews < ActiveRecord::Migration[8.1]
  def change
    add_column :reviews, :tags, :string, array: true, default: [], null: false
  end
end
