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

async function expandCard(trigger: HTMLAnchorElement, holder: HTMLElement) {
  if (!holder.hidden) {
    holder.hidden = true
    trigger.setAttribute('aria-expanded', 'false')
    return
  }
  if (!holder.childElementCount) {
    holder.innerHTML = '<div class="space-y-2 p-4"><div class="skeleton h-4 w-40"></div><div class="skeleton h-24"></div></div>'
    holder.hidden = false
    try {
      const url = new URL(trigger.dataset.slotExpand ?? '', window.location.origin)
      const response = await fetch(url, { headers: { Accept: 'text/html' } })
      if (!response.ok) throw new Error(String(response.status))
      holder.innerHTML = await response.text()
      reveal(holder)
    } catch {
      // The link still leads to the profile, where every time is.
      window.location.assign(trigger.href)
      return
    }
  }
  holder.hidden = false
  trigger.setAttribute('aria-expanded', 'true')
}

// The script-only controls of the strips on the page in view: on every page
// Turbo shows, not only the first.
export function revealSlotStrips() {
  reveal(document)
}

export function enableSlotStrips() {

  document.addEventListener('click', (event) => {
    const target = event.target as HTMLElement | null

    // «ещё» on a listing card: the full strip opens under the card. Without
    // script the same element is a link to the profile.
    const expand = target?.closest<HTMLAnchorElement>('[data-slot-expand]')
    if (expand) {
      const card = expand.closest<HTMLElement>('[data-dentist-card]')
      const holder = card?.querySelector<HTMLElement>('[data-slot-expanded]')
      if (!card || !holder) return
      event.preventDefault()
      void expandCard(expand, holder)
      return
    }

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
}
