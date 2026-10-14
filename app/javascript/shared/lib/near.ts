// "Рядом": ask the browser where the patient is, then reload the list with the
// point in the address (`?near=lat,lng`), where the server sorts by distance.
// The point is rounded here as well as on the server, so the precise position
// never leaves the phone. Script-only, so the button is hidden in the HTML and
// shown from here (views/shared/_near_chip.html.erb).
const round = (value: number) => Math.round(value * 1000) / 1000

export function enableNearButtons() {
  if (!('geolocation' in navigator)) return

  document.querySelectorAll<HTMLButtonElement>('[data-near]').forEach((button) => {
    button.hidden = false
    const label = button.querySelector<HTMLElement>('[data-near-label]')
    const idle = label?.textContent ?? ''

    button.addEventListener('click', () => {
      if (label) label.textContent = button.dataset.locating ?? idle
      button.disabled = true

      navigator.geolocation.getCurrentPosition(
        ({ coords }) => {
          const url = new URL(window.location.href)
          url.searchParams.set('near', `${round(coords.latitude)},${round(coords.longitude)}`)
          url.searchParams.delete('sort')
          url.searchParams.delete('page')
          window.location.assign(url.toString())
        },
        () => {
          if (label) label.textContent = idle
          button.disabled = false
          let note = button.nextElementSibling as HTMLElement | null
          if (!note?.hasAttribute('data-near-note')) {
            note = document.createElement('p')
            note.dataset.nearNote = ''
            note.setAttribute('role', 'status')
            note.className = 'basis-full text-sm text-ink-faint'
            button.after(note)
          }
          note.textContent = button.dataset.denied ?? ''
        },
        { enableHighAccuracy: false, timeout: 10_000, maximumAge: 5 * 60_000 },
      )
    })
  })
}
