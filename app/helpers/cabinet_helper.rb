# frozen_string_literal: true

# The signed-in part of the site (layouts/cabinet): the menu on a computer and
# the tab bar on a phone. One list, so the two never offer different things.
# A patient's tab bar holds what the app's tabs hold; whoever sees patients has
# their day first instead of the search. Everything else is a step from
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
    visits = Item.new(key: :visits, path: visits_path, icon: :list)
    profile = Item.new(key: :profile, path: account_path, icon: :person)
    if user.professional?
      day = user.clinic_admin? ? account_calendar_path : account_my_day_path
      return [Item.new(key: :day, path: day, icon: :calendar), inbox_item, visits, profile]
    end

    [Item.new(key: :search, path: city_dentists_path(city_slug: current_city_slug), icon: :search), visits, profile]
  end

  # The row over a page that takes the whole width (the calendar): the pages of
  # one role, :clinics or :doctor.
  def cabinet_row(role)
    return [calendar_item, inbox_item, clinics_item] if role == :clinics

    [my_day_item, inbox_item, *doctor_items.select { |item| item.key.in?(%i[schedule doctor]) }]
  end

  # The page in view is this item's, or (unless the item says exact) under it.
  def cabinet_item_active?(item)
    here = request.path
    here == item.path || (!item.exact && here.start_with?("#{item.path}/"))
  end

  # The tab bar lights one tab: «Профиль» stands for every cabinet page that
  # has no tab of its own.
  def cabinet_active_tab(tabs)
    tabs.select { |item| cabinet_item_active?(item) }.max_by { |item| item.path.length }
  end

  private

  def inbox_item = Item.new(key: :inbox, path: account_inbox_path, icon: :inbox)
  def calendar_item = Item.new(key: :calendar, path: account_calendar_path, icon: :calendar)
  def my_day_item = Item.new(key: :my_day, path: account_my_day_path, icon: :calendar)
  def clinics_item = Item.new(key: :clinics, path: account_clinics_path, icon: :building)

  def doctor_items
    [my_day_item, inbox_item,
     Item.new(key: :doctor, path: account_doctor_path, icon: :person),
     Item.new(key: :procedures, path: account_procedures_path, icon: :list),
     Item.new(key: :schedule, path: account_schedule_path, icon: :clock),
     Item.new(key: :cases, path: account_cases_path, icon: :photo),
     Item.new(key: :photo, path: account_photo_path, icon: :camera),
     Item.new(key: :details, path: account_details_path, icon: :education)]
  end

  def clinic_items(user)
    [calendar_item, (inbox_item unless user.dentist?), clinics_item].compact
  end
end
