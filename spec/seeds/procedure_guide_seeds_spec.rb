# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/seeds/procedure_guides').to_s

# The first guide texts: filled into the starting procedures, never over what
# someone has already written, and left waiting for review.
RSpec.describe ProcedureGuideSeeds do
  it 'fills empty guide fields in both languages and leaves them unreviewed' do
    service = Service.create!(name: 'Лечение кариеса', category: 'Терапия')

    expect(described_class.apply!).to eq(['lechenie-kariesa'])

    service.reload
    expect(service.guide(:ru).stages.size).to eq(6)
    expect(service.guide(:ru).faq.size).to eq(4)
    expect(service.guide(:kk).about).to start_with('Кариес — тіс')
    expect(service).not_to be_guide_reviewed
  end

  it 'never overwrites an edited text, and does nothing the second time' do
    service = Service.create!(name: 'Лечение пульпита', category: 'Терапия', guide_about_ru: 'Своё')

    described_class.apply!

    expect(service.reload.guide_about_ru).to eq('Своё')
    expect(service.guide_stages_ru).to be_present
    expect(described_class.apply!).to eq([])
  end

  it 'has every part in both languages for every procedure' do
    described_class::GUIDES.each_value do |texts|
      expect(texts.keys).to contain_exactly(:ru, :kk)
      texts.each_value { |parts| expect(parts.keys).to match_array(Service::GUIDE_PARTS) }
    end
  end
end
