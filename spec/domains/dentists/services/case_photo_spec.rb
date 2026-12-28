# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Dentists::Services::CasePhoto do
  it 'drops the metadata a phone writes into the file' do
    upload = photo_upload
    expect(File.binread(upload.tempfile.path)).to include(CasePhotoFixtures::CAMERA) # the fixture is honest

    prepared = described_class.prepare(upload)

    expect(prepared[:io].read).not_to include(CasePhotoFixtures::CAMERA)
  end

  it 'replaces a file name that may be the patient\'s with a neutral one' do
    prepared = described_class.prepare(photo_upload(filename: 'Иванов_до.jpg'))

    expect(prepared[:filename]).to match(/\Acase-photo-\h{12}\.jpg\z/)
    expect(prepared[:content_type]).to eq('image/jpeg')
  end

  it 'caps the size of what is stored' do
    big = Vips::Image.black(3000, 1000).add(100).cast(:uchar).write_to_buffer('.jpg')

    prepared = described_class.prepare(photo_upload(big))

    expect(Vips::Image.new_from_buffer(prepared[:io].read, '').width).to eq(described_class::MAX_EDGE)
  end

  it 'reads the type from the bytes, and hands a non-photo on as something the model refuses' do
    upload = photo_upload('#!/bin/sh echo hi', filename: 'photo.jpg', content_type: 'image/jpeg')

    expect(described_class.prepare(upload)).to include(content_type: 'application/octet-stream', filename: 'not-a-photo')
  end
end
