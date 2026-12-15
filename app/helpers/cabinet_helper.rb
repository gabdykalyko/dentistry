# frozen_string_literal: true

# The signed-in part of the site (layouts/cabinet): the menu on a computer and
# the tab bar on a phone. One list, so the two never offer different things.
# The tab bar holds what the app's tabs hold; everything else is a step from
# «Профиль», as in the app.
module CabinetHelper
  Item = Data.define(:key, :path, :icon, :exact) do
    def initialize(key:, path:, icon:, exact: false) = super
  end

  # Groups of the menu, each [heading key, items], for whoever is signed in.
  def cabinet_menu(user = current_user)
    groups = [[:mine, [Item.new(key: :visits, path: visits_path, icon: :list),
                       Item.new(key: :profile, path: account_path, icon: :person, exact: true)]]]
    groups << [:doctor, doctor_items] if user.dentist?
    groups << [:clinics, clinic_items(user)] if user.clinic_admin? || user.dentist?
    groups << [:join, join_items(user)] unless user.dentist? && user.clinic_admin?
    groups.reject { |_heading, items| items.empty? }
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

  # Requests to answer. A screen of the app until the inbox is a page here.
  def cabinet_inbox_path
    app_screen_path('/inbox')
  end

  def doctor_items
    [Item.new(key: :inbox, path: cabinet_inbox_path, icon: :inbox),
     Item.new(key: :doctor, path: app_screen_path('/doctor'), icon: :person),
     Item.new(key: :schedule, path: app_screen_path('/schedule'), icon: :calendar),
     Item.new(key: :cases, path: account_cases_path, icon: :photo),
     Item.new(key: :photo, path: account_photo_path, icon: :camera),
     Item.new(key: :details, path: account_details_path, icon: :education)]
  end

  def clinic_items(user)
    items = []
    items << Item.new(key: :inbox, path: cabinet_inbox_path, icon: :inbox) unless user.dentist?
    items << Item.new(key: :clinics, path: app_screen_path('/clinics'), icon: :building) if user.clinic_admin?
    items
  end

  # The way in for a doctor or a clinic that is not one yet.
  def join_items(user)
    items = []
    items << Item.new(key: :become_doctor, path: app_screen_path('/doctor'), icon: :person) unless user.dentist?
    items << Item.new(key: :register_clinic, path: app_screen_path('/clinics/new'), icon: :building) unless user.clinic_admin?
    items
  end
end
