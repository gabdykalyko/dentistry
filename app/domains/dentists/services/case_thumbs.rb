# frozen_string_literal: true

module Dentists
  module Services
    # Before and after photos for a page of dentist cards, newest case first
    # and within a case its before ahead of its after:
    # { dentist_profile_id => [CasePhoto, …] }, in one query.
    class CaseThumbs
      PER_CARD = 4

      def self.for(dentist_ids)
        ::CasePhoto.joins(:dentist_case)
                   .merge(DentistCase.approved)
                   .where(dentist_cases: { dentist_profile_id: dentist_ids })
                   .where(stage: %w[before after])
                   .includes(:dentist_case, image_attachment: :blob)
                   .order('dentist_cases.created_at DESC', :position, :created_at)
                   .group_by { |photo| photo.dentist_case.dentist_profile_id }
                   .transform_values { |photos| pairs(photos) }
      end

      def self.pairs(photos)
        photos.group_by(&:dentist_case_id).values
              .flat_map { |shots| shots.sort_by { |photo| photo.stage_before? ? 0 : 1 } }
              .first(PER_CARD)
      end
    end
  end
end
