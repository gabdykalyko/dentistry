# frozen_string_literal: true

# A patient's review of a dentist or a clinic, earned by a completed
# appointment. That link is the whole point: it is why these ratings mean more
# than stars from anyone who wanders past, and it is what stops review spam
# without a moderation queue in front of every honest review.
class Review < ApplicationRecord
  RATING_RANGE = 1..5
  # What patients choose a dentist by, as things a reviewer can tick. Fixed, so
  # they can be counted; new ones go at the end so old reviews keep their order.
  TAGS = %w[painless explained attentive on_time price_as_quoted clean].freeze

  belongs_to :author, class_name: 'User'
  belongs_to :appointment
  belongs_to :reviewable, polymorphic: true
  belongs_to :reviewed_by, class_name: 'User', optional: true
  has_many :reports, class_name: 'ReviewReport', dependent: :destroy

  enum :status, { approved: 'approved', rejected: 'rejected' }

  validates :rating, presence: true, inclusion: { in: RATING_RANGE }
  validate :tags_are_known
  validate :appointment_belongs_to_author
  validate :appointment_is_completed
  validate :reviewable_matches_appointment

  scope :visible, -> { where(status: :approved) }
  scope :recent_first, -> { order(created_at: :desc) }

  after_destroy :refresh_reviewable_rating
  after_save :refresh_reviewable_rating

  # Everything a patient could review after a given appointment.
  def self.targets_for(appointment)
    [appointment.dentist_profile, appointment.clinic].compact
  end

  # How often each tag was given, most frequent first.
  def self.tag_counts
    pluck(:tags).flatten.tally.sort_by { |tag, count| [-count, TAGS.index(tag)] }
  end

  def tags=(values)
    super(Array(values).compact_blank.uniq)
  end

  def self.pending_for(user)
    return Review.none if user.blank?

    Appointment.where(patient: user, status: :completed)
               .where.missing(:review)
  end

  private

  def tags_are_known
    errors.add(:tags, :inclusion) unless (tags - TAGS).empty?
  end

  def appointment_belongs_to_author
    return if appointment.blank? || author.blank?
    return if appointment.patient_id == author_id

    errors.add(:appointment, :invalid)
  end

  def appointment_is_completed
    return if appointment.blank?
    return if appointment.completed? && appointment.visit_time_passed?

    errors.add(:appointment, :invalid)
  end

  def reviewable_matches_appointment
    return if appointment.blank? || reviewable.blank?
    return if self.class.targets_for(appointment).include?(reviewable)

    errors.add(:reviewable, :invalid)
  end

  # Counters are cached on the target so a list page can show and sort by
  # rating without a join per row.
  def refresh_reviewable_rating
    scope = Review.visible.where(reviewable_type:, reviewable_id:)
    count = scope.count

    # update_columns on purpose: these are cached counters, and running the
    # target's validations and callbacks from here would recurse.
    reviewable.update_columns( # rubocop:disable Rails/SkipsModelValidations
      reviews_count: count,
      rating_average: count.zero? ? nil : scope.average(:rating).round(2)
    )
  end
end
