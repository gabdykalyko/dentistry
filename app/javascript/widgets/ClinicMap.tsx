import React from 'react'
import L from 'leaflet'
import 'leaflet/dist/leaflet.css'
import { pickCopy } from '@shared/lib/i18n/copy'

// A map of the clinics on this page: the list's clinics, or one clinic on its
// own page. Rails renders the points into the placeholder's props, so the map
// asks nothing of the API and the page means the same without it.
//
// Leaflet with OpenStreetMap: no key, no fee. The tiles are muted in CSS
// (index.css, .clinic-map) to sit on the warm paper ground instead of shouting
// over it, and markers are drawn rather than loaded as images, in the pine
// accent. To move to another tile provider, change TILES and its attribution.
const TILES = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'
const ATTRIBUTION = '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
const PINE = '#1f6f5c'

export type MapPoint = {
  name: string
  address: string
  latitude: number
  longitude: number
  url: string
  dentists?: string[]
}

type Props = {
  points: MapPoint[]
  near?: { latitude: number; longitude: number } | null
  // On a list the map waits behind a button; on a clinic's page it is open.
  collapsed?: boolean
}

const copy = pickCopy({
  ru: { show: 'Показать на карте', hide: 'Скрыть карту', you: 'Вы здесь', open: 'Открыть' },
  kk: { show: 'Картадан көрсету', hide: 'Картаны жасыру', you: 'Сіз осындасыз', open: 'Ашу' },
})

const escape = (text: string) =>
  text.replace(/[&<>"']/g, (char) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[char]!)

function LeafletMap({ points, near }: Pick<Props, 'points' | 'near'>) {
  const element = React.useRef<HTMLDivElement>(null)

  React.useEffect(() => {
    if (!element.current) return
    const map = L.map(element.current, { scrollWheelZoom: false, attributionControl: true })
    L.tileLayer(TILES, { attribution: ATTRIBUTION, maxZoom: 19 }).addTo(map)

    const bounds = L.latLngBounds([])
    points.forEach((point) => {
      const position = L.latLng(point.latitude, point.longitude)
      bounds.extend(position)
      const dentists = point.dentists?.length ? `<br>${point.dentists.map(escape).join(', ')}` : ''
      L.circleMarker(position, { radius: 9, color: '#ffffff', weight: 2, fillColor: PINE, fillOpacity: 1 })
        .addTo(map)
        .bindPopup(
          `<strong>${escape(point.name)}</strong><br>${escape(point.address)}${dentists}` +
            `<br><a href="${escape(point.url)}">${copy.open} →</a>`,
        )
    })

    if (near) {
      const position = L.latLng(near.latitude, near.longitude)
      bounds.extend(position)
      L.circleMarker(position, { radius: 6, color: PINE, weight: 2, fillColor: '#ffffff', fillOpacity: 1 })
        .addTo(map)
        .bindTooltip(copy.you)
    }

    if (bounds.isValid()) map.fitBounds(bounds, { padding: [32, 32], maxZoom: 16 })
    return () => {
      map.remove()
    }
  }, [points, near])

  return <div ref={element} className="clinic-map h-80 w-full overflow-hidden rounded-xl border border-line" />
}

export function ClinicMap({ points, near = null, collapsed = false }: Props) {
  const [open, setOpen] = React.useState(!collapsed)
  if (points.length === 0) return null

  // A fragment, so on a list the button sits among the filter chips (the
  // placeholder is display: contents) and the map takes a row of its own.
  return (
    <>
      {collapsed && (
        <button
          type="button"
          onClick={() => setOpen((value) => !value)}
          aria-expanded={open}
          className="inline-flex items-center gap-1.5 rounded-full border border-line bg-surface px-4 py-2 text-sm text-ink transition hover:border-line-strong"
        >
          <svg aria-hidden="true" viewBox="0 0 24 24" className="h-4 w-4" fill="none" stroke="currentColor" strokeWidth="1.8">
            <path d="M9 4 3 6v14l6-2 6 2 6-2V4l-6 2-6-2zM9 4v14M15 6v14" strokeLinejoin="round" />
          </svg>
          {open ? copy.hide : copy.show}
        </button>
      )}
      {open && (
        <div className={collapsed ? 'mt-2 basis-full' : undefined}>
          <LeafletMap points={points} near={near} />
        </div>
      )}
    </>
  )
}
