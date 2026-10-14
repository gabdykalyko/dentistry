# frozen_string_literal: true

class Avo::Resources::CasePhoto < Avo::BaseResource
  self.icon = 'tabler/outline/camera'
  def fields
    field :image, as: :file, is_image: true
    field :stage, as: :select, options: I18n.t('case_photos.stage', locale: :ru).to_h { |value, label| [label, value.to_s] }
    field :view, as: :select, options: I18n.t('case_photos.view', locale: :ru).to_h { |value, label| [label, value.to_s] }
    field :position, as: :number
    field :dentist_case, as: :belongs_to
  end
end
