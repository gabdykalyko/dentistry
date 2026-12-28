# frozen_string_literal: true

require 'rails_helper'

# A code the islands do not know is printed to the patient as it is
# («SLOT_UNAVAILABLE»), so every booking code needs words in each language.
RSpec.describe 'Booking error messages' do # rubocop:disable RSpec/DescribeClass
  codes = Appointments::GQL::Appointments::CreateMutation.constants.grep(/_ERROR\z/)
                                                         .map { |name| Appointments::GQL::Appointments::CreateMutation.const_get(name) }
  let(:source) do
    Rails.root.join('app/javascript/shared/lib/i18n/errors.ts').read.split('const mutationErrorMessages').last
  end

  codes.each do |code|
    it "has ru, kk and en words for #{code}" do
      expect(source.scan(/^\s+#{code}: '/).size).to eq(3)
    end
  end
end
