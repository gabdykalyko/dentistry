// The cabinet's calendar (views/account/calendars). The page works without
// this: the panel closes with a link and the date is a form.
const REM_PER_MINUTE = 2.25 / 30 // CalendarHelper::REM_PER_MINUTE

const panel = () => document.getElementById('calendar_panel')
const unpick = () => document.querySelectorAll('[data-picked]').forEach((cell) => cell.removeAttribute('data-picked'))
const closePanel = () => {
  panel()?.replaceChildren()
  unpick()
}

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

// Who is calling: once the whole number is typed, the clinic's own patients with
// it. Sent as a form, so the phone never stands in an address.
let asked = ''
const askKnown = async (field: HTMLInputElement) => {
  const form = field.form
  const list = form?.querySelector<HTMLElement>('[data-known-patients]')
  const url = form?.dataset.knownUrl
  const digits = field.value.replace(/\D/g, '')
  if (!form || !list || !url || digits === asked) return
  asked = digits
  if (digits.length < 10) return list.replaceChildren()

  const body = new FormData()
  body.set('guest_phone', field.value)
  const token = document.querySelector<HTMLMetaElement>('meta[name="csrf-token"]')?.content ?? ''
  const response = await fetch(url, { method: 'POST', body, headers: { 'X-CSRF-Token': token } }).catch(() => null)
  // Another number was typed meanwhile: this answer is about somebody else.
  if (!response?.ok || digits !== asked) return
  list.innerHTML = await response.text()
  const known = list.querySelectorAll<HTMLElement>('[data-known-patient]')
  const name = form.querySelector<HTMLInputElement>('[name="guest_name"]')
  if (known.length === 1 && name && !name.value) name.value = known[0].dataset.knownPatient ?? ''
}

export function enableCalendar() {
  window.setInterval(moveNow, 60_000)
  document.addEventListener('turbo:load', fadeToast)
  document.addEventListener('turbo:render', fadeToast)

  // The half hour the open form is about stays marked in the grid.
  document.addEventListener('click', (event) => {
    const opener = (event.target as HTMLElement | null)?.closest('[data-calendar-grid] a[data-turbo-frame]')
    if (!opener) return
    unpick()
    if (opener.matches('[data-calendar-cell]')) opener.setAttribute('data-picked', '')
  })

  document.addEventListener('click', (event) => {
    if (!(event.target as HTMLElement | null)?.closest('[data-calendar-close]')) return
    event.preventDefault()
    closePanel()
  })

  document.addEventListener('input', (event) => {
    const field = event.target as HTMLInputElement | null
    if (field?.matches('[data-known-phone]')) void askKnown(field)
  })

  document.addEventListener('click', (event) => {
    const known = (event.target as HTMLElement | null)?.closest<HTMLElement>('[data-known-patient]')
    const name = known?.closest('form')?.querySelector<HTMLInputElement>('[name="guest_name"]')
    if (!known || !name) return
    name.value = known.dataset.knownPatient ?? ''
    name.focus()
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
    // A procedure brings its length.
    if (field?.matches('[data-calendar-service]')) {
      const minutes = (event.target as HTMLSelectElement).selectedOptions[0]?.dataset.minutes
      const choice = field.form?.querySelector<HTMLInputElement>(`[name="minutes"][value="${minutes}"]`)
      if (choice) choice.checked = true
      return
    }
    if (!field?.value) return
    if (field.matches('[data-calendar-date]')) field.form?.requestSubmit()
    // Another day in the panel's form: the same form with that day's times.
    if (field.matches('[data-calendar-reload]') && field.form) {
      const url = new URL(field.dataset.calendarReload ?? '', window.location.origin)
      new FormData(field.form).forEach((value, name) => {
        if (typeof value === 'string' && !['_method', 'authenticity_token', 'time', 'guest_phone', 'guest_name'].includes(name)) url.searchParams.set(name, value)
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
