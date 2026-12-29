# frozen_string_literal: true

Rails.application.routes.draw do
  # Local, not a constant: routes.rb is re-evaluated on reload.
  slug = /[a-z0-9]+(?:-[a-z0-9]+)*/

  # Machines, not people: no locale, no city, nothing to translate.
  mount GraphiQL::Rails::Engine, at: '/graphiql', graphql_path: '/graphql' if Rails.env.development?
  post '/graphql', to: 'graphql#execute'
  # Devise for the session and the JWT only: signing in is the Telegram bot
  # (GraphQL), so its HTML sign-in, sign-up and password pages stay unrouted.
  devise_for :users, skip: %i[sessions registrations passwords]
  devise_scope :user do
    delete 'users/sign_out' => 'users/sessions#destroy', as: :destroy_user_session
  end

  get 'up' => 'rails/health#show', as: :rails_health_check

  # Error pages in the site's own style and language (config.exceptions_app).
  match '404' => 'errors#not_found', via: :all
  match '500' => 'errors#internal_error', via: :all

  # The Telegram bot's updates (sign-in confirmations, staff invites).
  post 'telegram/webhook' => 'telegram_webhook#create', as: :telegram_webhook

  # The app's file uploads. Everything else it does goes through /graphql.
  post 'api/cases' => 'api/cases#create', as: :api_cases

  # Links to dentistry.kz that open the app (AppLinksController).
  get '.well-known/apple-app-site-association' => 'app_links#apple', format: false
  get '.well-known/assetlinks.json' => 'app_links#android', format: false

  # /app was the Expo app's web build (ADR 0001); its screens are pages of the
  # site now, and each address moves to its page for good (AppRedirectsController).
  get 'app' => 'app_redirects#show'
  get 'app/*path' => 'app_redirects#show', format: false

  # Funnel steps a client sees and the server does not (EventsController).
  post 'events' => 'events#create', as: :events

  get 'robots.txt' => 'sitemaps#robots', as: :robots, defaults: { format: 'text' }
  get 'sitemap.xml' => 'sitemaps#show', as: :sitemap, defaults: { format: 'xml' }

  # Everything a person reads. Russian has no prefix, so every address that was
  # already published and indexed is untouched; Kazakh is the same page under
  # /kk. The constraint is what keeps `/dentists` from being read as a locale.
  scope '(:locale)', locale: /kk/ do
    # Public pages. Anything a stranger can land on gets a real address: these
    # are what search engines index and what people paste into chats. Listings
    # are plural and take slugs, a single profile is singular and takes an id,
    # so the two can never be confused for each other.
    get 'dentists' => 'dentists#index', as: :dentists
    get 'dentists/:city_slug' => 'dentists#index', as: :city_dentists,
        constraints: { city_slug: slug }
    get 'dentists/:city_slug/:specialization_slug' => 'dentists#index', as: :city_specialization_dentists,
        constraints: { city_slug: slug, specialization_slug: slug }

    get 'clinics' => 'clinics#index', as: :clinics
    get 'clinics/:city_slug' => 'clinics#index', as: :city_clinics,
        constraints: { city_slug: slug }

    get 'procedures' => 'procedures#index', as: :procedures
    get 'procedures/:city_slug' => 'procedures#index', as: :city_procedures,
        constraints: { city_slug: slug }
    get 'procedures/:city_slug/:service_slug' => 'procedures#show', as: :city_service_procedures,
        constraints: { city_slug: slug, service_slug: slug }

    # The journal: articles, notes and facts, found by searching for a symptom.
    get 'journal' => 'journal#index', as: :journal
    get 'suggest' => 'suggestions#new', as: :new_suggestion
    post 'suggest' => 'suggestions#create', as: :suggestion
    get 'journal/:slug' => 'journal#show', as: :journal_post, constraints: { slug: }

    get 'dentist/:id' => 'dentists#show', as: :dentist
    # A listing card's free times from another day (SlotsController).
    get 'slots/:membership_id' => 'slots#show', as: :membership_slots
    get 'clinic/:id' => 'clinics#show', as: :clinic

    # The city is picked once and remembered, not filtered on every page.
    post 'city' => 'cities#update', as: :city

    # Private surfaces: no search engine has any business here.
    # The signed-in part of the site (ADR 0002): Rails pages like the rest.
    get 'account' => 'account#show', as: :account
    get 'account/delete' => 'account#confirm_deletion', as: :account_deletion
    delete 'account' => 'account#destroy'
    patch 'account' => 'account#update'

    # A dentist's own clinical cases. Server-rendered forms: a file upload that
    # works without JavaScript, and nothing here needs the React account area.
    get 'account/cases' => 'account/cases#index', as: :account_cases
    get 'account/cases/new' => 'account/cases#new', as: :new_account_case
    post 'account/cases' => 'account/cases#create'
    delete 'account/cases/:id' => 'account/cases#destroy', as: :account_case
    get 'account/photo' => 'account/photos#show', as: :account_photo
    patch 'account/photo' => 'account/photos#update'
    delete 'account/photo' => 'account/photos#destroy'
    # Education, courses, languages, children, WhatsApp: the profile facts
    # patients compare dentists by.
    get 'account/details' => 'account/details#show', as: :account_details
    patch 'account/details' => 'account/details#update'
    # The doctor's profile (years, about, specialisations) and their answers to
    # clinics that invite them; the schedule and days off; the inbox.
    get 'account/doctor' => 'account/doctors#show', as: :account_doctor
    patch 'account/doctor' => 'account/doctors#update'
    post 'account/clinics/:clinic_id/memberships' => 'account/memberships#create', as: :account_clinic_memberships
    patch 'account/memberships/:id/price' => 'account/memberships#price', as: :account_membership_price
    get 'account/join/:clinic_id' => 'account/joins#show', as: :account_join
    post 'account/join/:clinic_id' => 'account/joins#create'
    patch 'account/memberships/:id' => 'account/memberships#update', as: :account_membership
    delete 'account/memberships/:id' => 'account/memberships#destroy'
    get 'account/clinics' => 'account/clinics#index', as: :account_clinics
    get 'account/clinics/new' => 'account/clinics#new', as: :new_account_clinic
    post 'account/clinics' => 'account/clinics#create'
    get 'account/clinics/:id' => 'account/clinics#show', as: :account_clinic
    patch 'account/clinics/:id' => 'account/clinics#update'
    # Hours and pictures, set by the clinic for itself and for its doctors.
    get 'account/clinics/:clinic_id/hours' => 'account/hours#show', as: :account_clinic_hours
    patch 'account/clinics/:clinic_id/hours' => 'account/hours#update'
    get 'account/clinics/:clinic_id/doctors/:id/hours' => 'account/hours#show', as: :account_clinic_doctor_hours
    patch 'account/clinics/:clinic_id/doctors/:id/hours' => 'account/hours#update'
    get 'account/clinics/:clinic_id/doctors/:id/lengths' => 'account/visit_lengths#show', as: :account_clinic_doctor_lengths
    patch 'account/clinics/:clinic_id/doctors/:id/lengths' => 'account/visit_lengths#update'
    post 'account/clinics/:clinic_id/images' => 'account/clinic_images#create', as: :account_clinic_images
    delete 'account/clinics/:clinic_id/images/:id' => 'account/clinic_images#destroy', as: :account_clinic_image
    post 'account/clinics/:clinic_id/prices' => 'account/clinic_prices#create', as: :account_clinic_prices
    delete 'account/clinics/:clinic_id/prices/:id' => 'account/clinic_prices#destroy', as: :account_clinic_price
    # Who runs a clinic (ClinicPolicy): invitations its owners and admins
    # share, the invitee's page to accept one, taking an admin off or making
    # one an owner.
    post 'account/clinics/:clinic_id/admin_invitations' => 'account/clinic_admins#invite', as: :account_clinic_admin_invitations
    delete 'account/clinics/:clinic_id/admin_invitations/:id' => 'account/clinic_admins#revoke', as: :account_clinic_admin_invitation
    patch 'account/clinics/:clinic_id/admins/:id' => 'account/clinic_admins#make_owner', as: :account_clinic_admin
    delete 'account/clinics/:clinic_id/admins/:id' => 'account/clinic_admins#destroy'
    get 'account/clinic-invitations/:token' => 'account/clinic_invitations#show', as: :account_clinic_invitation
    post 'account/clinic-invitations/:token' => 'account/clinic_invitations#accept'
    delete 'account/clinic-invitations/:token' => 'account/clinic_invitations#decline'
    get 'account/procedures' => 'account/procedures#show', as: :account_procedures
    patch 'account/procedures' => 'account/procedures#update'
    get 'account/schedule' => 'account/schedules#show', as: :account_schedule
    post 'account/days_off' => 'account/days_off#create', as: :account_days_off
    delete 'account/days_off/:id' => 'account/days_off#destroy', as: :account_day_off
    # The calendar: the way in, a clinic's day or doctor's week, a doctor's own.
    # Not under account/clinics: those addresses open the app, which has none.
    get 'account/calendar' => 'account/calendars#index', as: :account_calendar
    get 'account/calendar/:clinic_id' => 'account/calendars#show', as: :account_clinic_calendar
    get 'account/my-day' => 'account/calendars#mine', as: :account_my_day
    post 'account/calendar/:clinic_id/busy' => 'account/busy_times#create', as: :account_clinic_busy_times
    delete 'account/calendar/:clinic_id/busy/:id' => 'account/busy_times#destroy', as: :account_clinic_busy_time
    post 'account/my-day/busy' => 'account/busy_times#create', as: :account_my_busy_times
    delete 'account/my-day/busy/:id' => 'account/busy_times#destroy', as: :account_my_busy_time
    post 'account/calendar/:clinic_id/visits' => 'account/patient_entries#create', as: :account_clinic_patient_entries
    post 'account/calendar/:clinic_id/known-patients' => 'account/patient_entries#known', as: :account_clinic_known_patients
    patch 'account/calendar/:clinic_id/visits/:visit' => 'account/visit_moves#update', as: :account_clinic_visit_move
    patch 'account/my-day/visits/:visit' => 'account/visit_moves#update', as: :account_my_visit_move
    post 'account/calendar/:clinic_id/days-off' => 'account/clinic_days_off#create', as: :account_clinic_calendar_days_off
    delete 'account/calendar/:clinic_id/days-off/:id' => 'account/clinic_days_off#destroy', as: :account_clinic_calendar_day_off
    get 'account/inbox' => 'account/inbox#index', as: :account_inbox
    get 'account/inbox/:id' => 'account/inbox#show', as: :account_request
    patch 'account/inbox/:id' => 'account/inbox#update'

    # What may and may not be published as a case. Public: dentists read it
    # before uploading, and it tells patients why the photos can be trusted.
    get 'cases/rules' => 'case_rules#show', as: :case_rules
    get 'privacy' => 'privacy#show', as: :privacy
    get 'for-clinics' => 'for_clinics#show', as: :for_clinics
    get 'terms' => 'legal#show', as: :terms, defaults: { document: 'terms' }
    get 'consent' => 'legal#show', as: :consent, defaults: { document: 'consent' }
    get 'cases/consent-form' => 'legal#show', as: :case_consent_form, defaults: { document: 'case_consent' }
    get 'cases/:case_id/report/new' => 'case_reports#new', as: :new_case_report
    post 'cases/:case_id/report' => 'case_reports#create', as: :case_report
    get 'reviews/:review_id/report/new' => 'review_reports#new', as: :new_review_report
    post 'reviews/:review_id/report' => 'review_reports#create', as: :review_report

    # A patient's own visits, behind the Telegram sign-in.
    get 'visits' => 'visits#show', as: :visits
    delete 'visits/:id' => 'visits#destroy', as: :visit

    # Leaving a review: entitled by a completed appointment, so the appointment
    # is the route's subject.
    get 'appointments/:appointment_id/review/new' => 'reviews#new', as: :new_appointment_review
    post 'appointments/:appointment_id/review' => 'reviews#create', as: :appointment_review

    # No format: otherwise /.env and every other dot-address is the front page.
    root 'home#show', format: false
  end

  # Staff panel (Avo) at /admin. Moderation lives here rather than in the SPA:
  # it has no design or SEO requirements, only a need to exist.
  mount_avo do
    # The panel's home: what is waiting for a decision (Avo::ToolsController).
    get 'queue', to: 'tools#queue', as: :queue
  end
end
