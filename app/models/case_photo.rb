# frozen_string_literal: true

# One photo of a clinical case: when it was taken (stage) and from where
# (view). The profile compares the same view across stages, so the left side
# before is shown next to the left side after, with the stages in between.
class CasePhoto < ApplicationRecord
  CONTENT_TYPES = %w[image/jpeg image/png image/webp].freeze
  MAX_SIZE = 15.megabytes

  belongs_to :dentist_case
  has_one_attached :image

  # Order matters: it is the order stages and views are shown in.
  enum :stage, { before: 'before', during: 'during', after: 'after' }, prefix: true, validate: true
  # Intraoral views and the smile only. Full-face photos identify the patient,
  # and are left out until there is a separate consent for them.
  enum :view, { front: 'front', right: 'right', left: 'left', upper: 'upper', lower: 'lower',
                smile: 'smile', xray: 'xray', other: 'other' }, prefix: true, validate: true

  # Every way a photo arrives — the dentist's form, the app, the staff panel —
  # goes through here, so a raw upload with its GPS, phone and file name (often
  # the patient's) is never what gets stored. Anything already prepared (a
  # blob, a hash from CasePhoto.prepare) passes.
  def image=(attachable)
    attachable = Dentists::Services::CasePhoto.prepare(attachable) if attachable.respond_to?(:tempfile)
    super
  end

  validates :image, presence: true
  validate :image_is_a_photo

  scope :in_display_order, lambda {
    in_order_of(:stage, stages.values).in_order_of(:view, views.values).order(:position, :created_at)
  }

  private

  def image_is_a_photo
    return unless image.attached?

    errors.add(:image, :invalid_type) unless CONTENT_TYPES.include?(image.blob.content_type)
    errors.add(:image, :too_large) if image.blob.byte_size > MAX_SIZE
  end
end
