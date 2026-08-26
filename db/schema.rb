# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_08_26_120000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "appointments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "clinic_branch_id"
    t.uuid "clinic_id", null: false
    t.text "comment"
    t.datetime "created_at", null: false
    t.uuid "dentist_profile_id", null: false
    t.string "guest_name"
    t.string "guest_phone"
    t.uuid "patient_id"
    t.datetime "requested_at", null: false
    t.datetime "responded_at"
    t.datetime "scheduled_at"
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.index ["clinic_branch_id"], name: "index_appointments_on_clinic_branch_id"
    t.index ["clinic_id"], name: "index_appointments_on_clinic_id"
    t.index ["dentist_profile_id"], name: "index_appointments_on_dentist_profile_id"
    t.index ["guest_phone"], name: "index_appointments_on_guest_phone"
    t.index ["patient_id"], name: "index_appointments_on_patient_id"
    t.index ["requested_at"], name: "index_appointments_on_requested_at"
    t.index ["status"], name: "index_appointments_on_status"
  end

  create_table "clinic_admins", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "accepted_at"
    t.uuid "clinic_id", null: false
    t.datetime "created_at", null: false
    t.datetime "invited_at"
    t.uuid "invited_by_id"
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.uuid "user_id", null: false
    t.index ["clinic_id", "user_id"], name: "index_clinic_admins_on_clinic_id_and_user_id", unique: true
    t.index ["status"], name: "index_clinic_admins_on_status"
    t.index ["user_id"], name: "index_clinic_admins_on_user_id"
  end

  create_table "clinic_branches", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.text "address", null: false
    t.string "city", null: false
    t.uuid "clinic_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "phone", null: false
    t.datetime "updated_at", null: false
    t.index ["clinic_id"], name: "index_clinic_branches_on_clinic_id"
  end

  create_table "clinic_memberships", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "clinic_branch_id"
    t.uuid "clinic_id", null: false
    t.datetime "confirmed_by_clinic_at"
    t.datetime "confirmed_by_dentist_at"
    t.integer "consultation_price"
    t.datetime "created_at", null: false
    t.uuid "dentist_profile_id", null: false
    t.string "status", default: "pending_clinic", null: false
    t.datetime "updated_at", null: false
    t.index ["clinic_id", "dentist_profile_id"], name: "index_clinic_memberships_unique", unique: true
    t.index ["dentist_profile_id"], name: "index_clinic_memberships_on_dentist_profile_id"
    t.index ["status"], name: "index_clinic_memberships_on_status"
  end

  create_table "clinic_services", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "clinic_id", null: false
    t.datetime "created_at", null: false
    t.text "notes"
    t.decimal "price_from", precision: 10, scale: 2
    t.decimal "price_to", precision: 10, scale: 2
    t.uuid "service_id", null: false
    t.uuid "service_variant_id"
    t.datetime "updated_at", null: false
    t.index ["clinic_id", "service_id", "service_variant_id"], name: "index_clinic_services_unique", unique: true
    t.index ["clinic_id"], name: "index_clinic_services_on_clinic_id"
    t.index ["service_id"], name: "index_clinic_services_on_service_id"
  end

  create_table "clinics", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.text "address", null: false
    t.string "city", null: false
    t.string "city_slug", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "district"
    t.string "district_slug"
    t.string "email", null: false
    t.string "name", null: false
    t.string "phone", null: false
    t.decimal "rating_average", precision: 3, scale: 2
    t.datetime "reviewed_at"
    t.uuid "reviewed_by_id"
    t.integer "reviews_count", default: 0, null: false
    t.string "status", default: "pending", null: false
    t.datetime "submitted_at"
    t.datetime "updated_at", null: false
    t.index ["city"], name: "index_clinics_on_city"
    t.index ["city_slug", "district_slug"], name: "index_clinics_on_city_slug_and_district_slug"
    t.index ["city_slug"], name: "index_clinics_on_city_slug"
    t.index ["name"], name: "index_clinics_on_name"
    t.index ["rating_average"], name: "index_clinics_on_rating_average"
    t.index ["status"], name: "index_clinics_on_status"
  end

  create_table "dentist_cases", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.uuid "dentist_profile_id", null: false
    t.text "description"
    t.string "procedure_type"
    t.datetime "reviewed_at"
    t.uuid "reviewed_by_id"
    t.string "status", default: "pending", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.integer "views_count", default: 0, null: false
    t.index ["dentist_profile_id"], name: "index_dentist_cases_on_dentist_profile_id"
    t.index ["procedure_type"], name: "index_dentist_cases_on_procedure_type"
    t.index ["status"], name: "index_dentist_cases_on_status"
  end

  create_table "dentist_profiles", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.text "bio"
    t.integer "consultation_price_from"
    t.datetime "created_at", null: false
    t.decimal "rating_average", precision: 3, scale: 2
    t.datetime "reviewed_at"
    t.uuid "reviewed_by_id"
    t.integer "reviews_count", default: 0, null: false
    t.string "status", default: "pending", null: false
    t.datetime "submitted_at"
    t.datetime "updated_at", null: false
    t.uuid "user_id", null: false
    t.integer "years_of_experience"
    t.index ["consultation_price_from"], name: "index_dentist_profiles_on_consultation_price_from"
    t.index ["rating_average"], name: "index_dentist_profiles_on_rating_average"
    t.index ["status"], name: "index_dentist_profiles_on_status"
    t.index ["user_id"], name: "index_dentist_profiles_on_user_id", unique: true
  end

  create_table "dentist_specializations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.uuid "dentist_profile_id", null: false
    t.uuid "specialization_id", null: false
    t.datetime "updated_at", null: false
    t.index ["dentist_profile_id", "specialization_id"], name: "index_dentist_specs_unique", unique: true
  end

  create_table "jwt_denylists", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "exp", null: false
    t.string "jti", null: false
    t.datetime "updated_at", null: false
    t.index ["exp"], name: "index_jwt_denylists_on_exp"
    t.index ["jti"], name: "index_jwt_denylists_on_jti", unique: true
  end

  create_table "opening_hours", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "clinic_id", null: false
    t.time "closes_at", null: false
    t.datetime "created_at", null: false
    t.time "opens_at", null: false
    t.datetime "updated_at", null: false
    t.integer "weekday", null: false
    t.index ["clinic_id", "weekday", "opens_at"], name: "index_opening_hours_on_clinic_id_and_weekday_and_opens_at", unique: true
    t.index ["clinic_id"], name: "index_opening_hours_on_clinic_id"
    t.check_constraint "closes_at > opens_at", name: "opening_hours_closes_after_opens"
    t.check_constraint "weekday >= 0 AND weekday <= 6", name: "opening_hours_weekday_range"
  end

  create_table "phone_verifications", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "attempts", default: 0, null: false
    t.string "code_digest", null: false
    t.datetime "consumed_at"
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.string "phone", null: false
    t.string "request_ip"
    t.datetime "updated_at", null: false
    t.datetime "verified_at"
    t.index ["phone", "created_at"], name: "index_phone_verifications_on_phone_and_created_at"
    t.index ["phone", "verified_at", "consumed_at"], name: "idx_on_phone_verified_at_consumed_at_2ed9e1f37e"
    t.index ["request_ip", "created_at"], name: "index_phone_verifications_on_request_ip_and_created_at"
  end

  create_table "reviews", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "appointment_id", null: false
    t.uuid "author_id", null: false
    t.text "body"
    t.datetime "created_at", null: false
    t.integer "rating", null: false
    t.uuid "reviewable_id", null: false
    t.string "reviewable_type", null: false
    t.datetime "reviewed_at"
    t.uuid "reviewed_by_id"
    t.string "status", default: "approved", null: false
    t.datetime "updated_at", null: false
    t.index ["appointment_id"], name: "index_reviews_on_appointment_id", unique: true
    t.index ["author_id"], name: "index_reviews_on_author_id"
    t.index ["reviewable_type", "reviewable_id", "status"], name: "index_reviews_on_reviewable_type_and_reviewable_id_and_status"
    t.index ["reviewable_type", "reviewable_id"], name: "index_reviews_on_reviewable"
    t.index ["reviewed_by_id"], name: "index_reviews_on_reviewed_by_id"
    t.check_constraint "rating >= 1 AND rating <= 5", name: "reviews_rating_range"
  end

  create_table "service_variants", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.uuid "service_id", null: false
    t.datetime "updated_at", null: false
    t.index ["service_id", "name"], name: "index_service_variants_on_service_id_and_name", unique: true
    t.index ["service_id"], name: "index_service_variants_on_service_id"
  end

  create_table "services", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "category", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_services_on_category"
    t.index ["name"], name: "index_services_on_name", unique: true
    t.index ["slug"], name: "index_services_on_slug", unique: true
  end

  create_table "specializations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "category"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_specializations_on_category"
    t.index ["name"], name: "index_specializations_on_name", unique: true
    t.index ["slug"], name: "index_specializations_on_slug", unique: true
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.boolean "email_verified", default: false, null: false
    t.string "encrypted_password", null: false
    t.string "first_name", null: false
    t.string "last_name"
    t.string "phone", null: false
    t.boolean "phone_verified", default: false, null: false
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.string "role", default: "user", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["phone"], name: "index_users_on_phone", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["role"], name: "index_users_on_role"
  end

  create_table "work_schedules", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "clinic_membership_id", null: false
    t.datetime "created_at", null: false
    t.time "ends_at", null: false
    t.time "starts_at", null: false
    t.datetime "updated_at", null: false
    t.integer "weekday", null: false
    t.index ["clinic_membership_id", "weekday", "starts_at"], name: "index_work_schedules_unique_slot", unique: true
    t.index ["clinic_membership_id"], name: "index_work_schedules_on_clinic_membership_id"
    t.check_constraint "ends_at > starts_at", name: "work_schedules_ends_after_starts"
    t.check_constraint "weekday >= 0 AND weekday <= 6", name: "work_schedules_weekday_range"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "appointments", "clinic_branches"
  add_foreign_key "appointments", "clinics"
  add_foreign_key "appointments", "dentist_profiles"
  add_foreign_key "appointments", "users", column: "patient_id"
  add_foreign_key "clinic_admins", "clinics"
  add_foreign_key "clinic_admins", "users"
  add_foreign_key "clinic_admins", "users", column: "invited_by_id"
  add_foreign_key "clinic_branches", "clinics"
  add_foreign_key "clinic_memberships", "clinic_branches"
  add_foreign_key "clinic_memberships", "clinics"
  add_foreign_key "clinic_memberships", "dentist_profiles"
  add_foreign_key "clinic_services", "clinics"
  add_foreign_key "clinic_services", "service_variants"
  add_foreign_key "clinic_services", "services"
  add_foreign_key "clinics", "users", column: "reviewed_by_id"
  add_foreign_key "dentist_cases", "dentist_profiles"
  add_foreign_key "dentist_cases", "users", column: "reviewed_by_id"
  add_foreign_key "dentist_profiles", "users"
  add_foreign_key "dentist_profiles", "users", column: "reviewed_by_id"
  add_foreign_key "dentist_specializations", "dentist_profiles"
  add_foreign_key "dentist_specializations", "specializations"
  add_foreign_key "opening_hours", "clinics"
  add_foreign_key "reviews", "appointments"
  add_foreign_key "reviews", "users", column: "author_id"
  add_foreign_key "reviews", "users", column: "reviewed_by_id"
  add_foreign_key "service_variants", "services"
  add_foreign_key "work_schedules", "clinic_memberships"
end
