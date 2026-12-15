# frozen_string_literal: true

class Avo::Resources::Review < Avo::BaseResource
  self.title = -> { "#{record.rating}★ #{record.author.full_name}" }
  self.icon = 'tabler/outline/star'
  self.includes = %i[author reviewable]

  def fields
    field :rating, as: :stars
    field :body, as: :textarea
    field 'Автор', as: :text, only_on: :index do
      record.author.full_name
    end
    field 'О ком', as: :text, only_on: :index do
      record.reviewable.is_a?(DentistProfile) ? record.reviewable.user.full_name : record.reviewable&.name
    end
    field :status, as: :select, options: Avo::Labels.options(:review, :status), sortable: true
    field :created_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', sortable: true, only_on: %i[index show]

    field :author, as: :belongs_to, hide_on: :index
    field :appointment, as: :belongs_to, hide_on: :index
    field :reviewable, as: :belongs_to, polymorphic_as: :reviewable, types: [DentistProfile, Clinic], hide_on: :index
    field :reviewed_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', hide_on: :index
    field :reviewed_by, as: :belongs_to, hide_on: :index
    field :reports, as: :has_many
  end

  def filters
    filter Avo::Filters::Status, arguments: { model: :review }
  end

  # A review publishes at once; moderation only takes abuse down, and can put
  # back what was taken down by mistake.
  def actions
    action Avo::Actions::HideReview
    action Avo::Actions::RestoreReview
  end
end
