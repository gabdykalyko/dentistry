# frozen_string_literal: true

# Stage 2 of the redesign. WhatsApp is how people in Almaty talk to a clinic,
# so a clinic (and, if they want, a dentist) can leave a number for the
# «Написать в WhatsApp» button. The profile gets what patients compare
# dentists by: education, courses and certificates, the languages of the
# appointment and whether they see children.
#
# All additive. The two columns with a default use a constant one, which
# PostgreSQL 11+ stores in the catalogue without rewriting the table.
class AddWhatsappAndDentistDetails < ActiveRecord::Migration[8.1]
  def change
    add_column :clinics, :whatsapp, :string

    add_column :dentist_profiles, :whatsapp, :string
    add_column :dentist_profiles, :education, :text
    add_column :dentist_profiles, :qualifications, :text
    add_column :dentist_profiles, :languages, :string, array: true, default: [], null: false
    add_column :dentist_profiles, :accepts_children, :boolean, default: false, null: false
  end
end
