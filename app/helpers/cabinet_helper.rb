# frozen_string_literal: true

# The signed-in part of the site (layouts/cabinet): the menu on a computer and
# the tab bar on a phone. One list, so the two never offer different things.
# The tab bar holds what the app's tabs hold; everything else is a step from
# «Профиль», as in the app.
module CabinetHelper
  Item = Data.define(:key, :path, :icon, :exact) do
    def initialize(key:, path:, icon:, exact: false) = super
  end

  # Groups of the menu, each [heading key, items], for whoever is signed in:
  # a patient has their own things only; a doctor gets the doctor's pages, a
  # clinic's admin the clinic's, someone who is both gets both. The way to
  # become a doctor or register a clinic is not here but in the footer
  # («Врачам и клиникам»), and in the doctor's page for a doctor.
  def cabinet_menu(user = current_user)
    groups = [[:mine, [Item.new(key: :visits, path: visits_path, icon: :list),
                       Item.new(key: :profile, path: account_path, icon: :person, exact: true)]]]
    groups << [:doctor, doctor_items] if user.dentist?
    groups << [:clinics, clinic_items(user)] if user.clinic_admin?
    groups
  end

  def cabinet_tabs(user = current_user)
    tabs = [Item.new(key: :search, path: city_dentists_path(city_slug: current_city_slug), icon: :search),
            Item.new(key: :visits, path: visits_path, icon: :list)]
    tabs << Item.new(key: :inbox, path: cabinet_inbox_path, icon: :inbox) if user.professional?
    tabs << Item.new(key: :profile, path: account_path, icon: :person)
    tabs
  end

  # The page in view is this item's, or (unless the item says exact) under it.
  def cabinet_item_active?(item)
    here = request.path
    here == item.path || (!item.exact && here.start_with?("#{item.path}/"))
  end

  private

  def cabinet_inbox_path
    account_inbox_path
  end

  def doctor_items
    [Item.new(key: :inbox, path: cabinet_inbox_path, icon: :inbox),
     Item.new(key: :doctor, path: account_doctor_path, icon: :person),
     Item.new(key: :procedures, path: account_procedures_path, icon: :list),
     Item.new(key: :schedule, path: account_schedule_path, icon: :calendar),
     Item.new(key: :cases, path: account_cases_path, icon: :photo),
     Item.new(key: :photo, path: account_photo_path, icon: :camera),
     Item.new(key: :details, path: account_details_path, icon: :education)]
  end

  def clinic_items(user)
    items = []
    items << Item.new(key: :inbox, path: cabinet_inbox_path, icon: :inbox) unless user.dentist?
    items << Item.new(key: :clinics, path: account_clinics_path, icon: :building)
    items
  end
end
