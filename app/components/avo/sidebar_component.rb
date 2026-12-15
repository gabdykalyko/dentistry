# frozen_string_literal: true

# Ejected from Avo 4.3 (bin/rails generate avo:eject --component
# Avo::SidebarComponent) for one reason: the free edition builds the sidebar as
# one alphabetical list of every model, and a moderator could not tell where
# their work was. SECTIONS groups the resources by task instead. Everything
# else is Avo's own; re-eject and re-apply SECTIONS after a major Avo upgrade.
class Avo::SidebarComponent < Avo::BaseComponent
  # [heading, icon, resource route names]. A resource missing from here is not
  # in the sidebar at all, so a new one has to be placed deliberately.
  SECTIONS = [
    ['Модерация', 'tabler/outline/shield-check', %w[dentist_profiles clinics dentist_cases case_reports reviews
                                                    review_reports]],
    ['Сайт', 'tabler/outline/world', %w[appointments users posts suggestions]],
    ['Каталог', 'tabler/outline/list-details', %w[services specializations]],
    ['Прочее', 'tabler/outline/dots', %w[clinic_memberships clinic_admins clinic_services clinic_branches
                                         work_schedules opening_hours case_photos service_variants]]
  ].freeze

  def sections
    by_route = resources.index_by(&:route_key)

    SECTIONS.filter_map do |title, icon, keys|
      items = keys.filter_map { |key| by_route[key] }
      [title, icon, items] if items.any?
    end
  end

  include Avo::Concerns::PrivateAccess

  prop :sidebar_open, default: false
  prop :for_mobile, default: false

  def dashboards
    return [] unless Avo.plugin_manager.installed?('avo-dashboards')

    Avo::Dashboards.dashboard_manager.dashboards_for_navigation
  end

  def resources
    Avo.resource_manager.resources_for_navigation helpers._current_user
  end

  def tools
    Avo.tool_manager.tools_for_navigation
  end

  def pages
    return [] unless Avo.plugin_manager.installed?('avo-forms')

    Avo::Forms::Core::Page.descendants.uniq(&:name).select(&:main_page?)
  end

  def stimulus_target
    @for_mobile ? 'mobileSidebar' : 'sidebar'
  end

  def custom_sidebar_component
    Avo::Sidebar::CustomSidebarComponent.new
  end

  def render_custom_sidebar?
    return false unless Avo.plugin_manager.installed?('avo-menu')

    custom_sidebar_component.render?
  end
end
