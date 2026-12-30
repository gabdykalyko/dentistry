# frozen_string_literal: true

# A clinical case: photos of one patient's treatment, by stage and view, shown
# on the dentist's profile and on the page of the procedure it belongs to.
# Patient photos are medical personal data, so the dentist must confirm the
# patient's written consent. A new dentist's first cases go through moderation
# before anyone sees them.
class DentistCase < ApplicationRecord
  include ModerationNotices

  # After this many approved cases, and no rejection in the last REJECTION_MEMORY,
  # a dentist has shown they follow the rules and new cases publish straight
  # away. Moderation can still take any case down.
  TRUSTED_AFTER = 3
  REJECTION_MEMORY = 90.days
  MAX_PHOTOS = 12

  belongs_to :dentist_profile
  belongs_to :service, optional: true
  belongs_to :reviewed_by, class_name: 'User', optional: true
  has_many :photos, -> { in_display_order }, class_name: 'CasePhoto', inverse_of: :dentist_case, dependent: :destroy
  has_many :reports, class_name: 'CaseReport', dependent: :destroy

  enum :status, { pending: 'pending', approved: 'approved', rejected: 'rejected' }

  validates :title, presence: true
  validates :visits_count, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :price_from, :price_to, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates_with PriceRangeValidator

  # What a dentist's own submission must carry. Staff creating a case in Avo,
  # and the cases from before photos existed, are not held to it.
  with_options on: :submission do
    validates :consent_confirmed_at, presence: { message: :consent_required }
    validate :before_and_after_present
    validates :photos, length: { maximum: MAX_PHOTOS }
  end

  # After the photos' own validations: «Фотографии имеет неверное значение»
  # says nothing to the person holding the file.
  validate :say_which_files_are_wrong

  scope :approved, -> { where(status: :approved) }

  def self.initial_status_for(dentist_profile)
    cases = dentist_profile.dentist_cases
    trusted = cases.approved.count >= TRUSTED_AFTER &&
              !cases.rejected.exists?(reviewed_at: REJECTION_MEMORY.ago..)

    trusted ? :approved : :pending
  end

  # Published cases per dentist, for a page of cards in one query.
  def self.published_counts(dentists)
    approved.where(dentist_profile_id: dentists.map(&:id)).group(:dentist_profile_id).count
  end

  def procedure_name(locale = I18n.locale)
    service&.title(locale) || procedure_type
  end

  # Photos that are not the dentist's own say whose they are and on what terms.
  Credit = Data.define(:authors, :article, :url, :licence, :licence_url)

  def credit
    Credit.new(**source_credit.symbolize_keys) if source_credit.present?
  end

  # What a profile compares: for each view that has both, the first before and
  # the last after side by side; the stages in between; and whatever is left.
  Layout = Data.define(:comparisons, :during, :rest)

  def photo_layout
    comparisons = photos.group_by(&:view).filter_map { |view, shots| comparison(view, shots) }
    paired = comparisons.flat_map { |_view, before, after| [before, after] }
    during = photos.select(&:stage_during?)

    Layout.new(comparisons:, during:, rest: photos.to_a - paired - during)
  end

  private

  def say_which_files_are_wrong
    return unless photos.any? { |photo| photo.errors.include?(:image) }

    errors.delete(:photos)
    errors.add(:base, I18n.t('account.cases.not_a_photo'))
  end

  def comparison(view, shots)
    before = shots.find(&:stage_before?)
    after = shots.reverse.find(&:stage_after?)
    [view, before, after] if before && after
  end

  def before_and_after_present
    stages = photos.map(&:stage)
    return if stages.include?('before') && stages.include?('after')

    errors.add(:base, :before_and_after)
  end
end
