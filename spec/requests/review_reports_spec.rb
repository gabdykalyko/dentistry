# frozen_string_literal: true

require 'rails_helper'

# Anyone can report a published review (App Store 1.2), on the site and in the
# app. A report hides nothing: reviews are what a dentist most wants gone, so a
# moderator decides.
RSpec.describe 'Reporting a review', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000710',
                   email: 'review-reports@example.com', status: :approved)
  end
  let!(:dentist) do
    user = User.create!(first_name: 'Айгерим', last_name: 'Сапарова', telegram_id: 680_101, password: 'password123')
    DentistProfile.create!(user:, status: :approved).tap do |profile|
      ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                               confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    end
  end
  let!(:patient) { User.create!(first_name: 'Дана', telegram_id: 680_102, password: 'password123') }
  let!(:review) do
    visit = Appointment.create!(patient:, dentist_profile: dentist, clinic:, requested_at: 3.days.ago, status: :completed)
    Review.create!(author: patient, appointment: visit, reviewable: dentist, rating: 1, body: 'Грубый врач')
  end

  def report(reason, comment: nil, locale: nil)
    post "#{"/#{locale}" if locale}/reviews/#{review.id}/report", params: { review_report: { reason:, comment: } }
  end

  describe 'on the site' do
    it 'offers the link under every review, on the dentist and the clinic pages' do
      get "/dentist/#{dentist.id}"
      expect(response.body).to include(%(href="/reviews/#{review.id}/report/new"), 'Пожаловаться')

      clinic_review = Review.create!(author: patient, appointment: review.appointment.dup.tap { |a| a.update!(requested_at: 4.days.ago) },
                                     reviewable: clinic, rating: 5)
      get "/kk/clinic/#{clinic.id}"
      expect(response.body).to include(%(href="/kk/reviews/#{clinic_review.id}/report/new"), 'Шағымдану')
    end

    it 'records the report and leaves the review up for a moderator' do
      get "/reviews/#{review.id}/report/new"
      expect(response.body).to include('Пожаловаться на отзыв', 'Грубый врач')

      report('offensive')

      expect(response.body).to include('Спасибо, жалоба отправлена')
      expect(review.reports.sole).to have_attributes(reason: 'offensive', status: 'open', reporter: nil)
      expect(review.reload).to be_approved
    end

    it 'asks what is wrong when the reason is «other», in the page language' do
      report('other', locale: 'kk')

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Не дұрыс емес екенін сипаттаңыз')
      expect(review.reports).to be_empty
    end

    it 'counts one open report per person and review' do
      login_as(dentist.user)

      2.times { report('not_a_visit') }

      expect(review.reports.sole.reporter).to eq(dentist.user)
    end

    it 'is not there for a hidden review' do
      review.update!(status: :rejected)

      get "/reviews/#{review.id}/report/new"

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'in the app' do
    let(:mutation) do
      <<~GRAPHQL
        mutation ReportReview($input: ReportReviewInput!) {
          reportReview(input: $input) { success errors { code field } }
        }
      GRAPHQL
    end

    def report_in_app(**input)
      graphql_request(query: mutation, variables: { input: { reviewId: review.id, **input } })
      response.parsed_body.dig('data', 'reportReview')
    end

    it 'files a report without an account' do
      expect(report_in_app(reason: 'spam')).to eq('success' => true, 'errors' => [])
      expect(review.reports.sole).to be_spam
    end

    it 'answers with a code the app can translate' do
      expect(report_in_app(reason: 'other')['errors']).to eq([{ 'code' => 'VALIDATION_ERROR', 'field' => 'comment' }])
      expect(report_in_app(reason: 'gossip')['errors']).to eq([{ 'code' => 'VALIDATION_ERROR', 'field' => 'reason' }])

      review.update!(status: :rejected)
      expect(report_in_app(reason: 'spam')['errors']).to eq([{ 'code' => 'REVIEW_NOT_FOUND', 'field' => nil }])
    end
  end

  it 'puts open reports in the moderators\' queue' do
    ReviewReport.file(review:, reporter: nil, reason: 'offensive', comment: nil)
    login_as(User.create!(first_name: 'Мод', telegram_id: 680_103, role: :moderator, password: 'password123'))

    get '/admin/queue'

    expect(response.body).to include('Жалобы на отзывы · 1', 'Оскорбления или угрозы — Дана')
  end

  it 'forgets the reporter when their account is deleted' do
    reporter = User.create!(first_name: 'Ерлан', telegram_id: 680_104, password: 'password123')
    filed = ReviewReport.file(review:, reporter:, reason: 'spam', comment: nil)

    Auth::Services::AccountDeletion.new(reporter).call

    expect(filed.reload.reporter_id).to be_nil
  end
end
