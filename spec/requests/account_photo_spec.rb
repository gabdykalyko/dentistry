# frozen_string_literal: true

require 'rails_helper'

# A dentist's portrait replaces the initials on every card. It goes through the
# same cleaning as a case photo before it is stored, and is cropped square.
RSpec.describe 'A dentist\'s photo', type: :request do
  let!(:user) do
    User.create!(phone: '+77030000501', email: 'portrait@example.com', first_name: 'Алия', last_name: 'Серикова',
                 password: 'password123', password_confirmation: 'password123')
  end
  let!(:dentist) { DentistProfile.create!(user:, status: :approved, years_of_experience: 6) }

  def upload(file = photo_upload(jpeg_with_exif(width: 80, height: 60)))
    patch '/account/photo', params: { dentist_profile: { photo: file } }
  end

  describe 'signed out or not a dentist' do
    it 'sends a stranger away' do
      get '/account/photo'
      expect(response).to redirect_to('/')

      upload
      expect(response).to redirect_to('/')
    end

    it 'sends a patient away and stores nothing' do
      patient = User.create!(phone: '+77030000502', email: 'patient-photo@example.com', first_name: 'Пациент',
                             last_name: 'Тест', password: 'password123', password_confirmation: 'password123')
      login_as(patient)

      upload

      expect(response).to redirect_to('/')
      expect(ActiveStorage::Attachment.where(name: 'photo').count).to eq(0)
    end
  end

  describe 'a dentist' do
    before { login_as(user) }

    it 'stores the photo square, without the phone\'s metadata or the original name' do
      upload

      expect(response).to redirect_to('/account/photo')
      photo = dentist.reload.photo
      expect(photo).to be_attached
      expect(photo.blob.download).not_to include(CasePhotoFixtures::CAMERA)
      expect(photo.filename.to_s).to start_with('dentist-photo-')
      image = Vips::Image.new_from_buffer(photo.blob.download, '')
      expect([image.width, image.height]).to eq([Dentists::Services::DentistPhoto::EDGE] * 2)
    end

    it 'refuses a file that is not a photo' do
      upload(photo_upload('%PDF-1.4 not an image', filename: 'диплом.pdf', content_type: 'image/jpeg'))

      expect(response).to redirect_to('/account/photo')
      expect(dentist.reload.photo).not_to be_attached
      expect(flash[:alert]).to be_present
    end

    it 'shows the photo on the card instead of the initials, and removes it' do
      clinic = Clinic.create!(name: 'Дент', description: 'Клиника', city: 'Алматы', address: 'ул. Абая 1',
                              phone: '+77030000503', email: 'photo-clinic@example.com', status: :approved)
      ClinicMembership.create!(clinic:, dentist_profile: dentist, status: :active,
                               confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
      upload

      get '/dentists/almaty'
      card = response.parsed_body.at_css('[data-dentist-card]')
      expect(card.at_css('img[alt]')['alt']).to eq(I18n.t('dentists.photo_alt', name: user.full_name))

      delete '/account/photo'
      expect(dentist.reload.photo).not_to be_attached
    end
  end
end
