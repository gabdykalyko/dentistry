import * as SecureStore from 'expo-secure-store'
import { useCallback, useEffect, useMemo, useState } from 'react'

import { CITIES } from '@/api/documents'
import type { CitiesQuery } from '@/api/generated/types'
import { keys, useGraphQL } from '@/api/query'

// The city a patient searches in, like the site's city in the header. It is
// remembered on the phone (not a secret, but SecureStore is the store the app
// already has); a city that has dropped off the server's list falls back to
// Almaty, then to the first one.
const CITY_KEY = 'dentistry.city'
const DEFAULT_CITY = 'almaty'

export function useCity() {
  const cities = useGraphQL<CitiesQuery>(keys.cities, CITIES, undefined, { staleTime: Infinity })
  const [chosen, setChosen] = useState<string | null>(null)

  useEffect(() => {
    SecureStore.getItemAsync(CITY_KEY)
      .then((slug) => slug && setChosen(slug))
      .catch(() => undefined)
  }, [])

  const list = useMemo(() => cities.data?.cities ?? [], [cities.data])
  const city = useMemo(
    () =>
      list.find((one) => one.slug === chosen) ??
      list.find((one) => one.slug === DEFAULT_CITY) ??
      list[0] ?? { slug: DEFAULT_CITY, name: null },
    [list, chosen],
  )

  const choose = useCallback((slug: string) => {
    setChosen(slug)
    SecureStore.setItemAsync(CITY_KEY, slug).catch(() => undefined)
  }, [])

  return { citySlug: city.slug, cityName: city.name, cities: list, choose }
}
