// The cabinet's calendar (views/account/calendars). The page works without
// this: the panel closes with a link and the date is a form.
const REM_PER_MINUTE = 2.25 / 30 // CalendarHelper::REM_PER_MINUTE

const panel = () => document.getElementById('calendar_panel')
const closePanel = () => panel()?.replaceChildren()

// Minutes since midnight in Almaty, whatever the computer's clock is set to.
const nowInAlmaty = () => {
  const parts = new Intl.DateTimeFormat('en-GB', {
    timeZone: 'Asia/Almaty', hour: '2-digit', minute: '2-digit', hourCycle: 'h23',
  }).formatToParts(new Date())
  const part = (type: string) => Number(parts.find((item) => item.type === type)?.value ?? 0)
  return part('hour') * 60 + part('minute')
}

// The clay line at the current time goes on moving on an open page.
const moveNow = () => {
  const now = nowInAlmaty()
  document.querySelectorAll<HTMLElement>('[data-calendar-now]').forEach((line) => {
    const first = Number(line.dataset.first)
    line.hidden = now < first || now > Number(line.dataset.last)
    line.style.top = `${(now - first) * REM_PER_MINUTE}rem`
  })
}

// «Время закрыто» lies over the grid, so it goes away by itself.
const TOAST_MS = 5000
const fadeToast = () => {
  const toast = document.querySelector('[data-calendar-toast] [role]')
  if (toast) window.setTimeout(() => toast.remove(), TOAST_MS)
}

export function enableCalendar() {
  window.setInterval(moveNow, 60_000)
  document.addEventListener('turbo:load', fadeToast)
  document.addEventListener('turbo:render', fadeToast)

  document.addEventListener('click', (event) => {
    if (!(event.target as HTMLElement | null)?.closest('[data-calendar-close]')) return
    event.preventDefault()
    closePanel()
  })

  document.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') closePanel()
  })

  // An answer given in the panel is done with: the page that comes back shows it.
  document.addEventListener('turbo:submit-end', (event) => {
    const done = (event as CustomEvent<{ success: boolean }>).detail.success
    if (done && (event.target as HTMLElement).closest('#calendar_panel')) closePanel()
  })

  document.addEventListener('change', (event) => {
    const field = event.target as HTMLInputElement | null
    if (!field?.value) return
    if (field.matches('[data-calendar-date]')) field.form?.requestSubmit()
    // Another day in the panel's form: the same form with that day's times.
    if (field.matches('[data-calendar-reload]') && field.form) {
      const url = new URL(field.dataset.calendarReload ?? '', window.location.origin)
      new FormData(field.form).forEach((value, name) => {
        if (typeof value === 'string' && !['_method', 'authenticity_token', 'time'].includes(name)) url.searchParams.set(name, value)
      })
      panel()?.setAttribute('src', url.toString())
    }
  })

  // Somebody else's change refreshes the page in place. What is open in the
  // panel stays: it may be half filled in.
  document.addEventListener('turbo:before-morph-element', (event) => {
    const element = event.target as HTMLElement
    if (element.id === 'calendar_panel' && element.childElementCount) event.preventDefault()
  })
}
