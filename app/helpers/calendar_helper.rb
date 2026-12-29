# frozen_string_literal: true

# Drawing the calendar (Account::CalendarsController).
module CalendarHelper
  # Half an hour is 2.25rem: a name fits on a line and a working day on a
  # screen and a half.
  REM_PER_MINUTE = 2.25 / 30

  VISIT_CLASSES = {
    'pending' => 'border-warn bg-warn-tint text-ink',
    'confirmed' => 'border-pine bg-pine-tint text-ink',
    'completed' => 'border-line-strong bg-canvas text-ink-soft'
  }.freeze
  TAKEN_CLASSES = 'border-ink-faint bg-sand text-ink-soft'

  def calendar_rem(minutes) = "#{(minutes * REM_PER_MINUTE).round(3)}rem"

  # top/height of a stretch, and its lane when two overlap.
  def calendar_place(from, to, origin:, lane: 0, lanes: 1)
    style = "top:#{calendar_rem(from - origin)};height:calc(#{calendar_rem(to - from)} - 2px)"
    return style if lanes == 1

    "#{style};left:calc(#{(100.0 * lane / lanes).round(2)}% + 2px);right:calc(#{(100.0 * (lanes - lane - 1) / lanes).round(2)}% + 2px)"
  end

  def calendar_clock(minutes) = minutes.divmod(60).map { |part| part.to_s.rjust(2, '0') }.join(':')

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

  # Opens the panel for this doctor at this minute of the day.
  def calendar_new_path(column, minute)
    calendar_path_with(at: (column.date.in_time_zone + minute.minutes).strftime('%Y-%m-%dT%H:%M'), for: column.dentist.id)
  end

  def calendar_event_classes(event)
    event.visit? ? VISIT_CLASSES.fetch(event.record.status, TAKEN_CLASSES) : TAKEN_CLASSES
  end

  def calendar_event_title(event)
    return t("clinic_calendar.kinds.#{event.record.kind}") if event.busy?

    event.visit? ? (event.record.patient_name || t('inbox.patient')) : t('clinic_calendar.elsewhere')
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

    column.hours.map { |from, to| "#{calendar_clock(from)}–#{calendar_clock(to % (24 * 60))}" }.join(', ')
  end
end
