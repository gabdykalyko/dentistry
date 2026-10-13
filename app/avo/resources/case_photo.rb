class Avo::Resources::CasePhoto < Avo::BaseResource
  def fields
    field :id, as: :id
    field :image, as: :file, is_image: true
    field :stage, as: :select, enum: ::CasePhoto.stages
    field :view, as: :select, enum: ::CasePhoto.views
    field :position, as: :number
    field :dentist_case, as: :belongs_to
  end
end
