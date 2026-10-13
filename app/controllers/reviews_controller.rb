# frozen_string_literal: true

# Leaving a review is a plain server-rendered form. No GraphQL: nothing but the
# browser needs it yet, and a form that works without JavaScript is one less
# thing that can break between a patient and their opinion.
class ReviewsController < ApplicationController
  before_action :require_login
  before_action :load_appointment

  def new
    @review = @appointment.build_review(author: current_user)
    @targets = Review.targets_for(@appointment)

    @page = PageMetadata.build(
      heading: t('reviews.new.heading'),
      description: t('reviews.new.description'),
      canonical: canonical_url,
      noindex: true
    )
  end

  def create
    @review = @appointment.build_review(review_params.merge(author: current_user))

    if @review.save
      redirect_to review_redirect_target, notice: t('reviews.published')
    else
      @targets = Review.targets_for(@appointment)
      @page = PageMetadata.build(heading: t('reviews.new.heading'), description: t('reviews.new.description'),
                                 canonical: canonical_url, noindex: true)
      render :new, status: :unprocessable_content
    end
  end

  private

  def require_login
    redirect_to root_path unless current_user
  end

  # Only the patient's own completed appointments, and only once each: the
  # unique index on appointment_id is the backstop, this is the friendly path.
  def load_appointment
    @appointment = Appointment.completed
                              .includes(:clinic, dentist_profile: :user)
                              .find_by!(id: params.expect(:appointment_id), patient: current_user)

    redirect_to root_path, alert: t('reviews.already_left') if @appointment.review.present?
  end

  def review_params
    permitted = params.expect(review: [:rating, :body, :target, { tags: [] }])
    target = Review.targets_for(@appointment).find { |candidate| candidate.to_gid.to_s == permitted[:target] }

    permitted.except(:target).merge(reviewable: target)
  end

  def review_redirect_target
    case @review.reviewable
    when Clinic then clinic_path(id: @review.reviewable)
    else dentist_path(id: @review.reviewable)
    end
  end
end
