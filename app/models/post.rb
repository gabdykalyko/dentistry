# frozen_string_literal: true

# A journal post. Three kinds:
# - an article on a condition or treatment, with a body and a dentist's check;
# - a "Что нового" note in the developer's voice;
# - a fact, short enough to sit on the home page.
#
# Articles and facts are medical information: they cannot be published until
# a dentist has checked them, and the page names who did.
class Post < ApplicationRecord
  KINDS = %w[article news fact].freeze

  has_rich_text :body

  belongs_to :reviewed_by_dentist, class_name: 'DentistProfile', optional: true
  belongs_to :specialization, optional: true
  belongs_to :service, optional: true

  enum :kind, { article: 'article', news: 'news', fact: 'fact' }, validate: true
  enum :status, { draft: 'draft', published: 'published' }, validate: true

  validates :title, presence: true
  validates :slug, presence: true, uniqueness: true
  validates :locale, inclusion: { in: %w[ru kk] }
  validates :reviewed_by_dentist, presence: true, if: -> { published? && (article? || fact?) }

  # Fixed when the post is created: a published URL must not move when the
  # title is edited.
  before_validation { self.slug = Slug.call(title) if slug.blank? && title.present? }
  before_save { self.published_at ||= Time.current if published? }

  scope :live, -> { published.where(published_at: ..Time.current).order(published_at: :desc) }

  # Kazakh pages show Kazakh posts and, until there are enough, the Russian
  # ones too. The view marks which language a post is in.
  scope :for_locale, ->(locale) { locale.to_s == 'kk' ? all : where(locale: 'ru') }

  def to_param = slug

  def medical? = article? || fact?
end
