# frozen_string_literal: true

# Reporting a published case. No account needed: the person most likely to
# report is a patient who sees their own photo. The rate limit is what keeps a
# competitor from taking somebody's cases down by the dozen, since privacy
# reports hide a case until a moderator looks.
class CaseReportsController < ApplicationController
  before_action :load_case
  rate_limit to: 5, within: 1.hour, only: :create,
             with: -> { redirect_to dentist_path(id: @dentist_case.dentist_profile_id), alert: t('case_reports.too_many') }

  def new
    @report = @dentist_case.reports.build
    set_page
  end

  def create
    @report = @dentist_case.reports.build(report_params.merge(reporter: current_user))
    set_page

    if @report.valid?
      @report.file!
      render :thanks
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def load_case
    @dentist_case = DentistCase.approved.includes(dentist_profile: :user).find(params.expect(:case_id))
  end

  def report_params
    params.expect(case_report: %i[reason comment])
  end

  def set_page
    @page = PageMetadata.build(heading: t('case_reports.new.heading'), description: t('case_reports.new.heading'),
                               canonical: canonical_url, noindex: true)
  end
end
