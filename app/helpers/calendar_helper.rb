# frozen_string_literal: true

# Drawing the calendar (Account::CalendarsController).
module CalendarHelper
  # Half an hour is 2.25rem: a name fits on a line and a working day on a
  # screen and a half.
  REM_PER_MINUTE = 2.25 / 30

  VISIT_CLASSES = {
    'pending' => 'border-warn bg-warn-tint text-ink',
    'confirmed' => 'border-pine bg-pine-tint text-ink',
    'completed' => 'border-line-strong bg-canvas text-ink-soft',
    'no_show' => 'border-danger bg-danger-tint text-ink'
  }.freeze
  TAKEN_CLASSES = 'border-ink-faint bg-sand text-ink-soft'

  def calendar_rem(minutes) = "#{(minutes * REM_PER_MINUTE).round(3)}rem"

  # top/height of a stretch, and its lane when two overlap.
  def calendar_place(from, to, origin:, lane: 0, lanes: 1)
    style = "top:#{calendar_rem(from - origin)};height:calc(#{calendar_rem(to - from)} - 2px)"
    return style if lanes == 1

    "#{style};left:calc(#{(100.0 * lane / lanes).round(2)}% + 2px);right:calc(#{(100.0 * (lanes - lane - 1) / lanes).round(2)}% + 2px)"
  end

  # Midnight at the end of a day is 00:00 too.
  def calendar_clock(minutes) = (minutes % (24 * 60)).divmod(60).map { |part| part.to_s.rjust(2, '0') }.join(':')

  # «30 мин», «1 ч», «1 ч 30 мин».
  def calendar_length(minutes)
    hours, rest = minutes.divmod(60)
    [(t('clinic_calendar.hours', count: hours) if hours.positive?),
     (t('clinic_calendar.minutes', count: rest) if rest.positive?)].compact.join(' ')
  end

  # Where a click on the event leads: nowhere for another clinic's.
  def calendar_event_path(event)
    return calendar_path_with(visit: event.record.id) if event.visit?

    calendar_path_with(busy: event.record.id) if event.busy?
  end

  # Opens the panel for this doctor at this minute of the day; with `to`, for
  # the whole free stretch, to choose a time inside it.
  def calendar_new_path(column, minute, to: nil)
    calendar_path_with(at: (column.date.in_time_zone + minute.minutes).strftime('%Y-%m-%dT%H:%M'), for: column.dentist.id, until: to)
  end

  # The half hours a visit or «занято» may start at inside the stretch, and
  # those it may end at.
  def stretch_starts(spot) = stretch_options(spot.from, spot.until - Appointment::DEFAULT_MINUTES)

  # Chosen at first: the start of the stretch, or today what has not passed yet.
  def stretch_first(spot)
    return spot.from unless spot.at.today?

    now = Time.current.seconds_since_midnight / 60
    stretch_starts(spot).map(&:last).find { |minute| minute + Appointment::DEFAULT_MINUTES > now } || spot.from
  end

  def stretch_ends(spot) = stretch_options(spot.from + Appointment::DEFAULT_MINUTES, spot.until)

  def calendar_event_classes(event)
    event.visit? ? VISIT_CLASSES.fetch(event.record.status, TAKEN_CLASSES) : TAKEN_CLASSES
  end

  def calendar_event_title(event)
    return t("clinic_calendar.kinds.#{event.record.kind}") if event.busy?

    event.visit? ? (visit_patient_name(event.record) || t('inbox.patient')) : t('clinic_calendar.elsewhere')
  end

  # The second line: what the colour says, in words. In a doctor's own day the
  # clinic too, when they work in several.
  def calendar_event_note(event, with_clinic: false)
    return unless event.visit?

    visit = event.record
    [(visit.clinic.bare_name if with_clinic), visit.service&.title, t("inbox.status.#{visit.status}")].compact.join(' · ')
  end

  def calendar_heading(dates)
    return l(dates.first, format: :long_day).upcase_first if dates.one?

    "#{l(dates.first, format: :day_and_month)} – #{l(dates.last, format: :day_and_month)}"
  end

  def calendar_hours_line(column)
    return t('clinic_calendar.day_off') if column.day_off?
    return t('clinic_calendar.not_working') if column.hours.empty?

    column.hours.map { |from, to| "#{calendar_clock(from)}–#{calendar_clock(to)}" }.join(', ')
  end

  # Only what is still to happen, or was confirmed and never answered for.
  def calendar_movable?(visit) = visit.pending? || visit.confirmed?

  # The day a visit is being moved to: the one asked for, else its own, and
  # never one that has passed.
  def move_date(visit)
    [Date.iso8601(params[:to].presence || visit.requested_at.to_date.iso8601), Date.current].max
  rescue Date::Error
    Date.current
  end

  # The day «Записать» is for: the one asked for, else the one on the screen.
  def entry_date
    [Date.iso8601(params[:to].presence || date.iso8601), Date.current].max
  rescue Date::Error
    Date.current
  end

  # The doctor's procedures with the length each takes here, for the script to
  # pick it.
  def entry_services(membership)
    lengths = membership.visit_lengths.pluck(:service_id, :minutes).to_h
    options = membership.dentist_profile.services.sort_by(&:title).map do |service|
      [service.title, service.id, { data: { minutes: lengths.fetch(service.id, VisitLength::DEFAULT) } }]
    end
    options_for_select(options, params[:service_id])
  end

  # «Был на приёме 3 раза, последний — 19 октября · не пришёл 1 раз»
  def known_patient_line(patient)
    came = t('clinic_calendar.known_visits', count: patient.visits)
    came += t('clinic_calendar.known_last', date: l(patient.last_on, format: :day_and_month)) if patient.last_on
    [came, (t('clinic_calendar.known_no_shows', count: patient.no_shows) if patient.no_shows.positive?)].compact.join(' · ')
  end

  # The starts free on that day, the doctor's hours first and the rest apart.
  # The half hour under way is «сейчас».
  def calendar_time_select(membership, date, chosen:, except: nil, **)
    open = Appointments::Services::OpenTimes.new(membership, date, except:)
    groups = [[t('clinic_calendar.in_hours'), open.within], [t('clinic_calendar.outside_hours'), open.outside]]
    options = groups.filter_map { |label, times| [label, times.map { |time| calendar_time_option(time) }] if times.any? }
    select_tag(:time, grouped_options_for_select(open.day_off? ? [] : options, chosen), id: nil, required: true, **)
  end

  private

  def stretch_options(first, last)
    first.step(last, Appointment::DEFAULT_MINUTES).map { |minute| [calendar_clock(minute), minute] }
  end

  def calendar_time_option(time)
    clock = l(time, format: :hour)
    [time <= Time.current ? t('clinic_calendar.right_now', time: clock) : clock, clock]
  end
end
