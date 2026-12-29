# frozen_string_literal: true

class ClinicMembership < ApplicationRecord
  belongs_to :clinic
  belongs_to :dentist_profile
  belongs_to :clinic_branch, optional: true

  has_many :work_schedules, dependent: :destroy
  has_many :visit_lengths, dependent: :destroy

  enum :status, {
    pending_clinic: 'pending_clinic',
    pending_dentist: 'pending_dentist',
    active: 'active',
    rejected: 'rejected'
  }

  validates :dentist_profile_id, uniqueness: { scope: :clinic_id }
  validates :consultation_price, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: TengeAmount::MAX,
                                                 only_integer: true }, allow_nil: true

  scope :active, -> { where(status: :active) }
  # What patients may be offered: a working place at a clinic that passed
  # moderation.
  scope :listed, -> { active.joins(:clinic).where(clinics: { status: 'approved' }) }
  scope :priced, -> { where.not(consultation_price: nil) }

  after_update :close_upcoming_visits, if: -> { saved_change_to_status?(from: 'active') }
  after_destroy :refresh_dentist_price_from
  after_destroy :close_upcoming_visits, if: :active?
  after_save :refresh_dentist_price_from
  after_commit :tell_dentist_of_invitation, on: %i[create update],
                                            if: -> { saved_change_to_status? && pending_dentist? }
  # A new request has the column's default status, which is not a "change".
  after_commit :tell_of_answer, on: %i[create update], if: -> { previously_new_record? || saved_change_to_status? }
  after_commit :tell_of_removal, on: :destroy

  # A stretch of a weekday, whoever set it.
  Hours = Data.define(:weekday, :starts_at, :ends_at)

  # The hours a patient books into here: the doctor's own, and until the clinic
  # sets them the clinic's opening hours, closed days included. Empty only when
  # neither is known. A list preloads `:work_schedules, clinic: :opening_hours`.
  def bookable_hours
    own = work_schedules.to_a
    return own if own.any?

    clinic.opening_hours.to_a.map { |hours| Hours.new(hours.weekday, hours.opens_at, hours.closes_at) }
  end

  # How long this doctor's procedure takes here.
  def visit_minutes(service)
    (service && visit_lengths.find_by(service:)&.minutes) || VisitLength::DEFAULT
  end

  def listed? = active? && clinic.approved?

  def confirm_by_clinic!
    update!(confirmed_by_clinic_at: Time.current)
    activate_if_both_confirmed!
  end

  def confirm_by_dentist!
    update!(confirmed_by_dentist_at: Time.current)
    activate_if_both_confirmed!
  end

  private

  # Invitations have their own job; a membership made whole at once (staff
  # onboarding) was nobody's news.
  def tell_of_answer
    before = status_previously_was
    event = case status
            when 'pending_clinic' then 'join_requested'
            when 'active' then { 'pending_clinic' => 'accepted', 'pending_dentist' => 'joined' }[before]
            when 'rejected' then { 'pending_clinic' => 'request_declined', 'pending_dentist' => 'invitation_declined' }[before]
            end
    TeamNoticeJob.perform_later(event, clinic, dentist_profile.user) if event
  end

  # Not when the clinic or the account itself is being deleted.
  def tell_of_removal
    TeamNoticeJob.perform_later('removed', clinic, dentist_profile.user) if active? && !destroyed_by_association
  end

  def close_upcoming_visits
    ::Appointments::Services::MembershipClosure.call(self)
  end

  def tell_dentist_of_invitation
    ClinicInvitationNoticeJob.perform_later(self)
  end

  # Cached on the dentist so a list page can show and sort by price without an
  # aggregate join per row.
  def refresh_dentist_price_from
    cheapest = dentist_profile.clinic_memberships.active.priced.minimum(:consultation_price)

    # update_column on purpose: a cached figure, and running the profile's
    # callbacks from here would come straight back.
    dentist_profile.update_column(:consultation_price_from, cheapest) # rubocop:disable Rails/SkipsModelValidations
  end

  def activate_if_both_confirmed!
    return unless confirmed_by_clinic_at? && confirmed_by_dentist_at?

    update!(status: :active)
  end
end
