# frozen_string_literal: true

require 'rails_helper'

# A case photo put in through the staff panel is cleaned like one from the
# dentist's form: no GPS, no phone, no file name that may be the patient's.
RSpec.describe 'Admin: case photos', type: :request do
  let(:admin) { User.create!(first_name: 'Админ', role: :admin, telegram_id: 770_001, password: 'x' * 32) }
  let(:dentist) { DentistProfile.create!(user: User.create!(first_name: 'Врач', password: 'x' * 32), status: :approved) }
  let(:dentist_case) { DentistCase.create!(dentist_profile: dentist, title: 'Имплант', status: :approved) }
  let(:photo) do
    CasePhoto.create!(dentist_case:, stage: :before, view: :front,
                      image: { io: StringIO.new(jpeg_with_exif), filename: 'old.jpg', content_type: 'image/jpeg' })
  end

  it 'strips what the phone wrote and renames the file' do
    login_as(admin)

    put "/admin/resources/case_photos/#{photo.id}", params: { case_photo: { image: photo_upload } }

    image = photo.reload.image
    expect(image.filename.to_s).to start_with('case-photo-')
    expect(image.filename.to_s).not_to include('Иванов')
    expect(image.blob.download).not_to include(CasePhotoFixtures::CAMERA)
  end
end
