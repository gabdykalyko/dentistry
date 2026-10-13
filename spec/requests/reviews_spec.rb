# frozen_string_literal: true

require 'rails_helper'

# A review is earned by a completed appointment. That link is the product
# decision worth protecting: it is why a rating here means more than stars from
# anyone who wanders past, and it is what keeps review spam out without putting
# a moderation queue in front of every honest review.
RSpec.describe 'Reviews', type: :request do
  let!(:clinic) do
    Clinic.create!(
      name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
      phone: '+77030000030', email: 'reviews-clinic@example.com', status: :approved
    )
  end
  let!(:dentist) do
    user = User.create!(
      phone: '+77030000031', email: 'reviews-dentist@example.com', first_name: 'Aruzhan', last_name: 'Saparova',
      password: 'password123', password_confirmation: 'password123'
    )
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: 9)
    ClinicMembership.create!(
      clinic:, dentist_profile: profile, status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
    profile
  end
  let!(:patient) do
    User.create!(
      phone: '+77030000032', email: 'patient@example.com', first_name: 'Дана',
      password: 'password123', password_confirmation: 'password123'
    )
  end

  def create_appointment(status:, patient_record: patient, requested_at: 3.days.ago)
    Appointment.create!(
      patient: patient_record, dentist_profile: dentist, clinic:,
      requested_at:, status:
    )
  end

  def sign_in_as(user)
    graphql_request(query: login_mutation,
                    variables: { input: { phone: user.phone, password: 'password123' } })
  end

  def post_review(appointment, target:, rating: 5, body: 'Всё понравилось', tags: nil)
    post "/appointments/#{appointment.id}/review",
         params: { review: { rating:, body:, target: target.to_gid.to_s, tags: }.compact }
  end

  describe 'why they can be trusted' do
    it 'says how reviews are earned, and when the last one came' do
      sign_in_as(patient)
      post_review(create_appointment(status: :completed), target: dentist)

      get "/dentist/#{dentist.id}"

      expect(response.body).to include(I18n.t('reviews.trust.heading'), I18n.t('reviews.trust.points').first)
      expect(response.body).to include(I18n.t('reviews.trust.latest', date: Time.current.strftime('%d.%m.%Y')))
    end
  end

  describe 'tags' do
    it 'keeps the tags a patient ticked and counts them on the profile' do
      first = create_appointment(status: :completed)
      second = create_appointment(status: :completed, requested_at: first.requested_at + 1.hour)
      sign_in_as(patient)

      post_review(first, target: dentist, tags: %w[painless explained])
      post_review(second, target: dentist, tags: %w[painless])

      get "/dentist/#{dentist.id}"
      summary = response.body[%r{#{Regexp.escape(I18n.t('reviews.patients_note'))}.*?</div>}m]
      expect(summary).to match(/#{I18n.t('reviews.tags.painless')}\s*<span[^>]*>2</)
      expect(summary.index(I18n.t('reviews.tags.painless'))).to be < summary.index(I18n.t('reviews.tags.explained'))
    end

    it 'refuses a tag that is not on the list' do
      sign_in_as(patient)

      expect { post_review(create_appointment(status: :completed), target: dentist, tags: %w[cheap]) }
        .not_to change(Review, :count)
    end
  end

  describe 'leaving one' do
    it 'lets a patient review the dentist after a completed visit' do
      appointment = create_appointment(status: :completed)
      sign_in_as(patient)

      expect { post_review(appointment, target: dentist) }.to change(Review, :count).by(1)

      expect(response).to redirect_to("/dentist/#{dentist.id}")
      expect(dentist.reload.rating_average).to eq(5.0)
      expect(dentist.reload.reviews_count).to eq(1)
    end

    it 'lets the same visit be reviewed for the clinic instead' do
      appointment = create_appointment(status: :completed)
      sign_in_as(patient)

      post_review(appointment, target: clinic, rating: 4)

      expect(response).to redirect_to("/clinic/#{clinic.id}")
      expect(clinic.reload.rating_average).to eq(4.0)
    end

    it 'refuses a visit that has not happened yet' do
      appointment = create_appointment(status: :confirmed)
      sign_in_as(patient)

      post_review(appointment, target: dentist)

      expect(response).to have_http_status(:not_found)
      expect(Review.count).to be_zero
    end

    it 'refuses someone else\'s visit' do
      other = User.create!(
        phone: '+77030000033', email: 'other-patient@example.com', first_name: 'Чужой',
        password: 'password123', password_confirmation: 'password123'
      )
      appointment = create_appointment(status: :completed, patient_record: other)
      sign_in_as(patient)

      post_review(appointment, target: dentist)

      expect(response).to have_http_status(:not_found)
      expect(Review.count).to be_zero
    end

    it 'refuses an anonymous visitor' do
      appointment = create_appointment(status: :completed)

      post_review(appointment, target: dentist)

      expect(response).to redirect_to('/')
      expect(Review.count).to be_zero
    end

    it 'allows only one review per visit' do
      appointment = create_appointment(status: :completed)
      sign_in_as(patient)
      post_review(appointment, target: dentist)

      expect { post_review(appointment, target: clinic) }.not_to change(Review, :count)
    end

    it 'rejects a rating outside the scale' do
      appointment = create_appointment(status: :completed)
      sign_in_as(patient)

      expect { post_review(appointment, target: dentist, rating: 9) }.not_to change(Review, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'refuses a target the visit had nothing to do with' do
      other_clinic = Clinic.create!(
        name: 'Другая', description: 'x', city: 'Астана', address: 'ул. Кенесары 1',
        phone: '+77030000034', email: 'other-clinic@example.com', status: :approved
      )
      appointment = create_appointment(status: :completed)
      sign_in_as(patient)

      expect { post_review(appointment, target: other_clinic) }.not_to change(Review, :count)
    end
  end

  describe 'the aggregate' do
    it 'averages the visible reviews and drops hidden ones' do
      first = create_appointment(status: :completed)
      second = Appointment.create!(
        patient:, dentist_profile: dentist, clinic:, requested_at: 5.days.ago, status: :completed
      )
      Review.create!(author: patient, appointment: first, reviewable: dentist, rating: 5)
      hidden = Review.create!(author: patient, appointment: second, reviewable: dentist, rating: 1)

      expect(dentist.reload.rating_average).to eq(3.0)

      hidden.update!(status: :rejected)

      expect(dentist.reload.rating_average).to eq(5.0)
      expect(dentist.reload.reviews_count).to eq(1)
    end
  end

  describe 'display' do
    it 'shows the rating on the dentist card and the review on the profile' do
      appointment = create_appointment(status: :completed)
      Review.create!(author: patient, appointment:, reviewable: dentist, rating: 5, body: 'Аккуратно и без боли')

      get '/dentists/almaty'
      expect(response.body).to include('★ 5.0', '1 отзыв')

      get "/dentist/#{dentist.id}"
      expect(response.body).to include('Аккуратно и без боли', 'Дана', 'После приёма')
    end

    it 'says so plainly when there are no reviews' do
      get "/dentist/#{dentist.id}"

      expect(response.body).to include('Пока без отзывов')
      expect(response.body).to include('только пациенты после состоявшегося приёма')
    end
  end
end
