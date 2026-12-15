# frozen_string_literal: true

# Reporting a published review, from the dentist's or the clinic's page. No
# account needed, like a case report; a report hides nothing, so the rate
# limit only keeps the moderators' queue readable.
class ReviewReportsController < ApplicationController
  before_action :load_review
  rate_limit to: 5, within: 1.hour, only: :create,
             with: -> { redirect_to subject_path, alert: t('review_reports.too_many') }

  def new
    @report = @review.reports.build
    set_page
  end

  def create
    form = params.fetch(:review_report, {})
    @report = ReviewReport.file(review: @review, reporter: current_user, reason: form[:reason], comment: form[:comment])
    set_page
    return render :thanks if @report.persisted?

    render :new, status: :unprocessable_content
  end

  private

  def load_review
    @review = Review.visible.includes(:author, :reviewable).find(params.expect(:review_id))
  end

  helper_method def subject_path
    subject = @review.reviewable
    subject.is_a?(Clinic) ? clinic_path(id: subject) : dentist_path(id: subject)
  end

  helper_method def subject_name
    subject = @review.reviewable
    subject.is_a?(Clinic) ? subject.name : subject.user.full_name
  end

  def set_page
    @page = PageMetadata.build(heading: t('review_reports.new.heading'), description: t('review_reports.new.heading'),
                               canonical: canonical_url, noindex: true)
  end
end
