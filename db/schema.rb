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

ActiveRecord::Schema[8.1].define(version: 2026_12_30_120100) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "btree_gist"
  enable_extension "pg_catalog.plpgsql"

  create_table "action_text_rich_texts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.text "body"
    t.string "record_type", null: false
    t.uuid "record_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "record_type", null: false
    t.uuid "record_id", null: false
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

  create_table "active_storage_variant_records", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "analytics_events", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "source"
    t.jsonb "properties", default: {}, null: false
    t.datetime "created_at", null: false
    t.index ["name", "created_at"], name: "index_analytics_events_on_name_and_created_at"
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
    t.datetime "reminded_at"
    t.boolean "overlap_allowed", default: false, null: false
    t.integer "duration_minutes", default: 30, null: false
    t.uuid "service_id"
    t.uuid "entered_by_id"
    t.index ["clinic_branch_id"], name: "index_appointments_on_clinic_branch_id"
    t.index ["clinic_id", "guest_phone"], name: "index_appointments_on_clinic_id_and_guest_phone", where: "(guest_phone IS NOT NULL)"
    t.index ["clinic_id"], name: "index_appointments_on_clinic_id"
    t.index ["dentist_profile_id", "clinic_id", "requested_at"], name: "index_appointments_on_active_slot", unique: true, where: "((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('confirmed'::character varying)::text]))"
    t.index ["dentist_profile_id"], name: "index_appointments_on_dentist_profile_id"
    t.index ["entered_by_id"], name: "index_appointments_on_entered_by_id"
    t.index ["guest_phone"], name: "index_appointments_on_guest_phone"
    t.index ["patient_id"], name: "index_appointments_on_patient_id"
    t.index ["requested_at"], name: "index_appointments_on_requested_at"
    t.index ["service_id"], name: "index_appointments_on_service_id"
    t.index ["status"], name: "index_appointments_on_status"
    t.check_constraint "duration_minutes >= 30 AND duration_minutes <= 480 AND (duration_minutes % 30) = 0", name: "appointments_duration_in_half_hours"
    t.exclusion_constraint "dentist_profile_id WITH =, tsrange(requested_at, (requested_at + ((duration_minutes)::double precision * 'PT1M'::interval))) WITH &&", where: "((status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying])::text[])) AND (NOT overlap_allowed)", using: :gist, name: "appointments_dentist_time_free"
  end

  create_table "busy_times", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "dentist_profile_id", null: false
    t.uuid "clinic_id"
    t.string "kind", default: "busy", null: false
    t.datetime "starts_at", null: false
    t.datetime "ends_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["clinic_id"], name: "index_busy_times_on_clinic_id"
    t.index ["dentist_profile_id", "starts_at"], name: "index_busy_times_on_dentist_profile_id_and_starts_at"
    t.check_constraint "ends_at > starts_at", name: "busy_times_ends_after_starts"
    t.exclusion_constraint "dentist_profile_id WITH =, tsrange(starts_at, ends_at) WITH &&", using: :gist, name: "busy_times_do_not_overlap"
  end

  create_table "case_photos", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "dentist_case_id", null: false
    t.string "stage", null: false
    t.string "view", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dentist_case_id"], name: "index_case_photos_on_dentist_case_id"
  end

  create_table "case_reports", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "dentist_case_id", null: false
    t.uuid "reporter_id"
    t.string "reason", null: false
    t.text "comment"
    t.string "status", default: "open", null: false
    t.datetime "resolved_at"
    t.uuid "resolved_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dentist_case_id"], name: "index_case_reports_on_dentist_case_id"
    t.index ["reporter_id"], name: "index_case_reports_on_reporter_id"
    t.index ["resolved_by_id"], name: "index_case_reports_on_resolved_by_id"
    t.index ["status"], name: "index_case_reports_on_status"
  end

  create_table "clinic_admin_invitations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "clinic_id", null: false
    t.uuid "created_by_id"
    t.string "token_digest", null: false
    t.string "telegram_username"
    t.datetime "expires_at", null: false
    t.datetime "accepted_at"
    t.uuid "accepted_by_id"
    t.datetime "revoked_at"
    t.uuid "revoked_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["accepted_by_id"], name: "index_clinic_admin_invitations_on_accepted_by_id"
    t.index ["clinic_id"], name: "index_clinic_admin_invitations_on_clinic_id"
    t.index ["created_by_id"], name: "index_clinic_admin_invitations_on_created_by_id"
    t.index ["revoked_by_id"], name: "index_clinic_admin_invitations_on_revoked_by_id"
    t.index ["token_digest"], name: "index_clinic_admin_invitations_on_token_digest", unique: true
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
    t.string "role", default: "admin", null: false
    t.datetime "removed_at"
    t.uuid "removed_by_id"
    t.index ["clinic_id", "user_id"], name: "index_clinic_admins_live", unique: true, where: "((status)::text <> 'removed'::text)"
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
    t.decimal "latitude", precision: 9, scale: 6
    t.decimal "longitude", precision: 9, scale: 6
    t.string "license_number"
    t.string "whatsapp"
    t.text "rejection_reason"
    t.index ["city"], name: "index_clinics_on_city"
    t.index ["city_slug", "district_slug"], name: "index_clinics_on_city_slug_and_district_slug"
    t.index ["city_slug"], name: "index_clinics_on_city_slug"
    t.index ["name"], name: "index_clinics_on_name"
    t.index ["rating_average"], name: "index_clinics_on_rating_average"
    t.index ["status"], name: "index_clinics_on_status"
  end

  create_table "days_off", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "dentist_profile_id", null: false
    t.date "starts_on", null: false
    t.date "ends_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "clinic_id"
    t.index ["clinic_id"], name: "index_days_off_on_clinic_id"
    t.index ["dentist_profile_id", "ends_on"], name: "index_days_off_on_dentist_profile_id_and_ends_on"
    t.index ["dentist_profile_id"], name: "index_days_off_on_dentist_profile_id"
    t.check_constraint "ends_on >= starts_on", name: "days_off_ends_after_starts"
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
    t.uuid "service_id"
    t.integer "visits_count"
    t.decimal "price_from", precision: 10, scale: 2
    t.decimal "price_to", precision: 10, scale: 2
    t.datetime "consent_confirmed_at"
    t.jsonb "source_credit"
    t.index ["dentist_profile_id"], name: "index_dentist_cases_on_dentist_profile_id"
    t.index ["procedure_type"], name: "index_dentist_cases_on_procedure_type"
    t.index ["service_id"], name: "index_dentist_cases_on_service_id"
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
    t.datetime "documents_verified_at"
    t.uuid "documents_verified_by_id"
    t.string "whatsapp"
    t.text "education"
    t.text "qualifications"
    t.string "languages", default: [], null: false, array: true
    t.boolean "accepts_children", default: false, null: false
    t.datetime "procedures_confirmed_at"
    t.index ["consultation_price_from"], name: "index_dentist_profiles_on_consultation_price_from"
    t.index ["documents_verified_by_id"], name: "index_dentist_profiles_on_documents_verified_by_id"
    t.index ["rating_average"], name: "index_dentist_profiles_on_rating_average"
    t.index ["status"], name: "index_dentist_profiles_on_status"
    t.index ["user_id"], name: "index_dentist_profiles_on_user_id", unique: true
  end

  create_table "dentist_services", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "dentist_profile_id", null: false
    t.uuid "service_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dentist_profile_id", "service_id"], name: "index_dentist_services_on_dentist_profile_id_and_service_id", unique: true
    t.index ["service_id"], name: "index_dentist_services_on_service_id"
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

  create_table "posts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "kind", null: false
    t.string "status", default: "draft", null: false
    t.string "locale", default: "ru", null: false
    t.string "title", null: false
    t.string "slug", null: false
    t.text "summary"
    t.datetime "published_at"
    t.uuid "reviewed_by_dentist_id"
    t.uuid "specialization_id"
    t.uuid "service_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kind", "status", "published_at"], name: "index_posts_on_kind_and_status_and_published_at"
    t.index ["reviewed_by_dentist_id"], name: "index_posts_on_reviewed_by_dentist_id"
    t.index ["service_id"], name: "index_posts_on_service_id"
    t.index ["slug"], name: "index_posts_on_slug", unique: true
    t.index ["specialization_id"], name: "index_posts_on_specialization_id"
  end

  create_table "push_devices", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "token", null: false
    t.string "platform", null: false
    t.string "locale", default: "ru", null: false
    t.datetime "last_seen_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token"], name: "index_push_devices_on_token", unique: true
    t.index ["user_id"], name: "index_push_devices_on_user_id"
  end

  create_table "review_reports", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "review_id", null: false
    t.uuid "reporter_id"
    t.string "reason", null: false
    t.text "comment"
    t.string "status", default: "open", null: false
    t.datetime "resolved_at"
    t.uuid "resolved_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["reporter_id"], name: "index_review_reports_on_reporter_id"
    t.index ["resolved_by_id"], name: "index_review_reports_on_resolved_by_id"
    t.index ["review_id"], name: "index_review_reports_on_review_id"
    t.index ["status"], name: "index_review_reports_on_status"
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
    t.string "tags", default: [], null: false, array: true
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
    t.string "name_kk"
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
    t.text "guide_about_ru"
    t.text "guide_about_kk"
    t.text "guide_stages_ru"
    t.text "guide_stages_kk"
    t.string "guide_duration_ru"
    t.string "guide_duration_kk"
    t.string "guide_visits_ru"
    t.string "guide_visits_kk"
    t.text "guide_faq_ru"
    t.text "guide_faq_kk"
    t.datetime "guide_reviewed_at"
    t.string "name_kk"
    t.text "keywords"
    t.integer "position", default: 0, null: false
    t.index ["category"], name: "index_services_on_category"
    t.index ["name"], name: "index_services_on_name", unique: true
    t.index ["slug"], name: "index_services_on_slug", unique: true
  end

  create_table "solid_queue_batch_executions", force: :cascade do |t|
    t.bigint "batch_id", null: false
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.index ["batch_id"], name: "index_solid_queue_batch_executions_on_batch_id"
    t.index ["job_id"], name: "index_solid_queue_batch_executions_on_job_id", unique: true
  end

  create_table "solid_queue_batches", force: :cascade do |t|
    t.string "active_job_batch_id"
    t.integer "completed_jobs", default: 0, null: false
    t.datetime "created_at", null: false
    t.string "description"
    t.datetime "enqueued_at"
    t.datetime "failed_at"
    t.integer "failed_jobs", default: 0, null: false
    t.datetime "finished_at"
    t.text "metadata"
    t.text "on_failure"
    t.text "on_finish"
    t.text "on_success"
    t.integer "total_jobs", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_batch_id"], name: "index_solid_queue_batches_on_active_job_batch_id", unique: true
    t.index ["finished_at"], name: "index_solid_queue_batches_on_finished_at"
  end

  create_table "solid_queue_blocked_executions", force: :cascade do |t|
    t.string "concurrency_key", null: false
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.bigint "job_id", null: false
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "error"
    t.bigint "job_id", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", force: :cascade do |t|
    t.string "active_job_id"
    t.text "arguments"
    t.bigint "batch_id"
    t.string "class_name", null: false
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "finished_at"
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.datetime "scheduled_at"
    t.datetime "updated_at", null: false
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["batch_id"], name: "index_solid_queue_jobs_on_batch_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "queue_name", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "hostname"
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.text "metadata"
    t.string "name", null: false
    t.integer "pid", null: false
    t.bigint "supervisor_id"
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.datetime "run_at", null: false
    t.string "task_key", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", force: :cascade do |t|
    t.text "arguments"
    t.string "class_name"
    t.string "command", limit: 2048
    t.datetime "created_at", null: false
    t.text "description"
    t.string "key", null: false
    t.integer "priority", default: 0
    t.string "queue_name"
    t.string "schedule", null: false
    t.boolean "static", default: true, null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.datetime "scheduled_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.string "key", null: false
    t.datetime "updated_at", null: false
    t.integer "value", default: 1, null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  create_table "specializations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "category"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.string "name_kk"
    t.index ["category"], name: "index_specializations_on_category"
    t.index ["name"], name: "index_specializations_on_name", unique: true
    t.index ["slug"], name: "index_specializations_on_slug", unique: true
  end

  create_table "suggestions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "dentist_name"
    t.string "clinic_name"
    t.string "city"
    t.text "comment"
    t.string "contact"
    t.string "status", default: "new", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["status"], name: "index_suggestions_on_status"
  end

  create_table "telegram_logins", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "token", null: false
    t.string "poll_secret_digest"
    t.string "purpose", default: "login", null: false
    t.string "status", default: "pending", null: false
    t.uuid "user_id"
    t.string "client_info"
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "locale"
    t.boolean "match_code", default: false, null: false
    t.index ["token"], name: "index_telegram_logins_on_token", unique: true
    t.index ["user_id"], name: "index_telegram_logins_on_user_id"
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email"
    t.boolean "email_verified", default: false, null: false
    t.string "encrypted_password", null: false
    t.string "first_name", null: false
    t.string "last_name"
    t.string "phone"
    t.boolean "phone_verified", default: false, null: false
    t.datetime "remember_created_at"
    t.string "role", default: "user", null: false
    t.datetime "updated_at", null: false
    t.datetime "deletion_requested_at"
    t.datetime "terms_accepted_at"
    t.string "terms_version"
    t.bigint "telegram_id"
    t.string "telegram_username"
    t.string "locale"
    t.string "pending_first_name"
    t.string "pending_last_name"
    t.datetime "name_requested_at"
    t.index ["deletion_requested_at"], name: "index_users_on_deletion_requested_at"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["phone"], name: "index_users_on_phone", unique: true
    t.index ["role"], name: "index_users_on_role"
    t.index ["telegram_id"], name: "index_users_on_telegram_id", unique: true
  end

  create_table "visit_lengths", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "clinic_membership_id", null: false
    t.uuid "service_id", null: false
    t.integer "minutes", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["clinic_membership_id", "service_id"], name: "index_visit_lengths_on_clinic_membership_id_and_service_id", unique: true
    t.index ["service_id"], name: "index_visit_lengths_on_service_id"
    t.check_constraint "minutes >= 30 AND minutes <= 480 AND (minutes % 30) = 0", name: "visit_lengths_in_half_hours"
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
  add_foreign_key "appointments", "services", on_delete: :nullify
  add_foreign_key "appointments", "users", column: "entered_by_id", on_delete: :nullify
  add_foreign_key "appointments", "users", column: "patient_id"
  add_foreign_key "busy_times", "clinics"
  add_foreign_key "busy_times", "dentist_profiles"
  add_foreign_key "case_photos", "dentist_cases"
  add_foreign_key "case_reports", "dentist_cases"
  add_foreign_key "case_reports", "users", column: "reporter_id"
  add_foreign_key "case_reports", "users", column: "resolved_by_id"
  add_foreign_key "clinic_admin_invitations", "clinics"
  add_foreign_key "clinic_admin_invitations", "users", column: "accepted_by_id", on_delete: :nullify
  add_foreign_key "clinic_admin_invitations", "users", column: "created_by_id", on_delete: :nullify
  add_foreign_key "clinic_admin_invitations", "users", column: "revoked_by_id", on_delete: :nullify
  add_foreign_key "clinic_admins", "clinics"
  add_foreign_key "clinic_admins", "users"
  add_foreign_key "clinic_admins", "users", column: "invited_by_id"
  add_foreign_key "clinic_admins", "users", column: "removed_by_id", on_delete: :nullify
  add_foreign_key "clinic_branches", "clinics"
  add_foreign_key "clinic_memberships", "clinic_branches"
  add_foreign_key "clinic_memberships", "clinics"
  add_foreign_key "clinic_memberships", "dentist_profiles"
  add_foreign_key "clinic_services", "clinics"
  add_foreign_key "clinic_services", "service_variants"
  add_foreign_key "clinic_services", "services"
  add_foreign_key "clinics", "users", column: "reviewed_by_id"
  add_foreign_key "days_off", "clinics"
  add_foreign_key "days_off", "dentist_profiles"
  add_foreign_key "dentist_cases", "dentist_profiles"
  add_foreign_key "dentist_cases", "services"
  add_foreign_key "dentist_cases", "users", column: "reviewed_by_id"
  add_foreign_key "dentist_profiles", "users"
  add_foreign_key "dentist_profiles", "users", column: "documents_verified_by_id"
  add_foreign_key "dentist_profiles", "users", column: "reviewed_by_id"
  add_foreign_key "dentist_services", "dentist_profiles", on_delete: :cascade
  add_foreign_key "dentist_services", "services", on_delete: :cascade
  add_foreign_key "dentist_specializations", "dentist_profiles"
  add_foreign_key "dentist_specializations", "specializations"
  add_foreign_key "opening_hours", "clinics"
  add_foreign_key "posts", "dentist_profiles", column: "reviewed_by_dentist_id"
  add_foreign_key "posts", "services"
  add_foreign_key "posts", "specializations"
  add_foreign_key "push_devices", "users"
  add_foreign_key "review_reports", "reviews"
  add_foreign_key "review_reports", "users", column: "reporter_id"
  add_foreign_key "review_reports", "users", column: "resolved_by_id"
  add_foreign_key "reviews", "appointments"
  add_foreign_key "reviews", "users", column: "author_id"
  add_foreign_key "reviews", "users", column: "reviewed_by_id"
  add_foreign_key "service_variants", "services"
  add_foreign_key "solid_queue_batch_executions", "solid_queue_batches", column: "batch_id", on_delete: :cascade
  add_foreign_key "solid_queue_batch_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "telegram_logins", "users", on_delete: :cascade
  add_foreign_key "visit_lengths", "clinic_memberships"
  add_foreign_key "visit_lengths", "services"
  add_foreign_key "work_schedules", "clinic_memberships"
end
