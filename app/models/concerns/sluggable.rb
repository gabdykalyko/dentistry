# frozen_string_literal: true

# Keeps a `slug` column in sync with a name-ish attribute and looks records up
# by it. The column is stored rather than derived per request so that a change
# to the transliteration table can never silently break a live URL.
module Sluggable
  extend ActiveSupport::Concern

  class_methods do
    def sluggable_from(attribute)
      before_validation { self.slug = Slug.call(public_send(attribute)) if slug.blank? || public_send(:"#{attribute}_changed?") }

      validates :slug, presence: true, uniqueness: true

      scope :by_slug, ->(slug) { where(slug: slug.to_s.downcase) }

      define_method(:to_param) { slug }
    end
  end
end
