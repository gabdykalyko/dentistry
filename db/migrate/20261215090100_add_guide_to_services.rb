# frozen_string_literal: true

# The procedure page as a guide for a patient: what the procedure is, its
# stages, how long it takes, how many visits, and the questions people ask.
# Russian and Kazakh side by side, because the catalogue itself is a handful
# of rows edited in the staff panel, not a translation system.
# `guide_reviewed_at` stays empty until the owner (and a dentist) has read the
# text; the panel shows which guides still wait for that.
class AddGuideToServices < ActiveRecord::Migration[8.1]
  def change
    add_column :services, :guide_about_ru, :text
    add_column :services, :guide_about_kk, :text
    add_column :services, :guide_stages_ru, :text
    add_column :services, :guide_stages_kk, :text
    add_column :services, :guide_duration_ru, :string
    add_column :services, :guide_duration_kk, :string
    add_column :services, :guide_visits_ru, :string
    add_column :services, :guide_visits_kk, :string
    add_column :services, :guide_faq_ru, :text
    add_column :services, :guide_faq_kk, :text
    add_column :services, :guide_reviewed_at, :datetime
  end
end
