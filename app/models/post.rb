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

  COVER_TYPES = CasePhoto::CONTENT_TYPES
  COVER_MAX_SIZE = CasePhoto::MAX_SIZE

  has_rich_text :body
  # A picture for the article's card and the top of its page, uploaded in the
  # staff panel. Not a patient photo: it is shown through a resized variant
  # with its metadata stripped, and without one the card draws an
  # illustration instead.
  has_one_attached :cover

  belongs_to :reviewed_by_dentist, class_name: 'DentistProfile', optional: true
  belongs_to :specialization, optional: true
  belongs_to :service, optional: true

  enum :kind, { article: 'article', news: 'news', fact: 'fact' }, validate: true
  enum :status, { draft: 'draft', published: 'published' }, validate: true

  validates :title, presence: true
  validates :slug, presence: true, uniqueness: true
  validates :locale, inclusion: { in: %w[ru kk] }
  validates :reviewed_by_dentist, presence: true, if: -> { published? && (article? || fact?) }
  validate :cover_is_a_picture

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

  private

  def cover_is_a_picture
    return unless cover.attached?

    errors.add(:cover, :invalid_type) unless COVER_TYPES.include?(cover.blob.content_type)
    errors.add(:cover, :too_large) if cover.blob.byte_size > COVER_MAX_SIZE
  end
end
