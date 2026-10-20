// The arrows, the date field and "Показать ещё" on a listing card's free times
// (views/shared/_slot_strip.html.erb). Paging fetches the same partial from
// SlotsController for another day and swaps it in, so a paged strip is
// rendered, translated and booked exactly like the first one: its time links
// are still intercepted by the booking dialog, which listens on the document.
//
// Everything here is delegated from the document, so strips swapped in later
// need no setup of their own beyond showing their script-only controls.
const reveal = (root: ParentNode) => {
  root.querySelectorAll<HTMLElement>('[data-slot-strip] [data-js-only]').forEach((element) => {
    element.hidden = false
  })
  root.querySelectorAll<HTMLElement>('[data-slot-strip] [data-no-js]').forEach((element) => {
    element.hidden = true
  })
}

async function load(strip: HTMLElement, from: string) {
  const url = new URL(strip.dataset.url ?? '', window.location.origin)
  url.searchParams.set('from', from)
  strip.setAttribute('aria-busy', 'true')
  strip.style.opacity = '0.5'
  try {
    const response = await fetch(url, { headers: { Accept: 'text/html' } })
    if (!response.ok) throw new Error(String(response.status))
    const holder = document.createElement('div')
    holder.innerHTML = await response.text()
    const next = holder.querySelector<HTMLElement>('[data-slot-strip]')
    if (!next) throw new Error('no strip')
    reveal(holder)
    strip.replaceWith(next)
  } catch {
    // Leave the old strip as it was; its links still work.
    strip.style.opacity = ''
    strip.removeAttribute('aria-busy')
  }
}

export function enableSlotStrips() {
  reveal(document)

  document.addEventListener('click', (event) => {
    const target = event.target as HTMLElement | null
    const strip = target?.closest<HTMLElement>('[data-slot-strip]')
    if (!strip) return

    const nav = target?.closest<HTMLButtonElement>('[data-slot-from]')
    if (nav && !nav.disabled) {
      void load(strip, nav.dataset.slotFrom ?? '')
      return
    }

    const more = target?.closest<HTMLButtonElement>('[data-slot-more]')
    if (more) {
      strip.querySelectorAll<HTMLElement>('[data-slot-extra]').forEach((link) => {
        link.hidden = false
      })
      strip.querySelectorAll<HTMLElement>('[data-slot-phone-extra]').forEach((link) => {
        link.classList.remove('max-sm:hidden')
      })
      more.hidden = true
    }
  })

  document.addEventListener('change', (event) => {
    const input = event.target as HTMLInputElement | null
    if (!input?.matches('[data-slot-date]') || !input.value) return
    const strip = input.closest<HTMLElement>('[data-slot-strip]')
    if (strip) void load(strip, input.value)
  })
}
