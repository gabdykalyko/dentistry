import { Tabs, router } from 'expo-router'
import { useInfiniteQuery } from '@tanstack/react-query'
import { useMemo, useState } from 'react'
import * as Location from 'expo-location'
import { ActivityIndicator, FlatList, Modal, Pressable, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native'

import { LoadFailed } from '@/components/LoadFailed'
import { graphql } from '@/api/client'
import { keys, useGraphQL } from '@/api/query'
import { CATALOGUE, DENTIST_CARDS } from '@/api/documents'
import type { CatalogueQuery, CatalogueQueryVariables, DentistCardsQuery, DentistCardsQueryVariables } from '@/api/generated/types'
import { type Card, DentistCard } from '@/components/DentistCard'
import { usePullToRefresh } from '@/components/pull-to-refresh'
import { useCity } from '@/lib/city'
import { problemFilters, type SearchFilter } from '@/lib/problems'
import { useSession } from '@/lib/session'
import { track } from '@/lib/track'
import { colors, radius, space } from '@/lib/theme'

const SORTS = ['default', 'distance', 'price', 'rating', 'experience'] as const

type Point = { latitude: number; longitude: number }

// About a hundred metres: enough to sort by, not enough to say where someone
// lives. The server rounds the same way.
const round = (value: number) => Math.round(value * 1000) / 1000

// Patients start here, signed in or not: a problem, a name or a procedure,
// then cards with the free times on them.
export default function SearchScreen() {
  const { copy } = useSession()
  const text = copy.search
  const [input, setInput] = useState('')
  const [query, setQuery] = useState('')
  const [filter, setFilter] = useState<SearchFilter | null>(null)
  const [sort, setSort] = useState<(typeof SORTS)[number]>('default')
  const [near, setNear] = useState<Point | null>(null)
  const [locating, setLocating] = useState(false)
  const [nearError, setNearError] = useState<string | null>(null)

  const [choosingCity, setChoosingCity] = useState(false)

  const { citySlug, cityName, cities, choose } = useCity()
  // Only the problems somebody in this city can be booked for.
  const catalogue = useGraphQL<CatalogueQuery, CatalogueQueryVariables>(keys.catalogue, CATALOGUE, { citySlug }, { staleTime: 300_000 })
  const filters = useMemo<SearchFilter[]>(
    () =>
      catalogue.data
        ? problemFilters(
            text.problems,
            new Set(catalogue.data.specializations.map((item) => item.slug)),
            new Set(catalogue.data.services.map((item) => item.slug)),
          )
        : [],
    [catalogue.data, text.problems],
  )

  const variables = useMemo<DentistCardsQueryVariables>(
    () => ({
      citySlug,
      query: query || undefined,
      specializationSlug: filter?.specializationSlug,
      serviceSlug: filter?.serviceSlug,
      // With a point and nothing else picked, the server sorts by distance.
      sort: sort === 'default' || sort === 'distance' ? undefined : sort,
      nearLatitude: near?.latitude,
      nearLongitude: near?.longitude,
    }),
    [citySlug, query, filter, sort, near],
  )

  // Page after page as the list scrolls; a new search starts from the first.
  const listing = useInfiniteQuery({
    queryKey: [...keys.dentistCards, variables],
    queryFn: ({ pageParam }) =>
      graphql<DentistCardsQuery, DentistCardsQueryVariables>(DENTIST_CARDS, { ...variables, page: pageParam }),
    initialPageParam: 1,
    getNextPageParam: (last) =>
      last.dentistCards.page < last.dentistCards.totalPages ? last.dentistCards.page + 1 : undefined,
  })
  const cards = useMemo<Card[]>(() => listing.data?.pages.flatMap((one) => one.dentistCards.cards) ?? [], [listing.data])
  const total = listing.data?.pages[0]?.dentistCards.totalCount ?? 0
  const loading = listing.isFetching
  // Nothing to show because nothing came, not because nobody was found.
  const failed = listing.isError && !listing.data
  const retry = () => {
    void listing.refetch()
    void catalogue.refetch()
  }
  const refreshControl = usePullToRefresh(listing.refetch)

  const pick = (next: SearchFilter | null) => {
    setFilter(next)
    setQuery('')
    setInput('')
  }

  // "Рядом": where the phone is, asked once, used to sort and never stored.
  const locate = async () => {
    setNearError(null)
    setLocating(true)
    try {
      const { granted } = await Location.requestForegroundPermissionsAsync()
      if (!granted) {
        setNearError(text.nearDenied)
        return
      }
      const { coords } = await Location.getCurrentPositionAsync({ accuracy: Location.Accuracy.Balanced })
      setNear({ latitude: round(coords.latitude), longitude: round(coords.longitude) })
      setSort('distance')
    } catch {
      setNearError(text.nearDenied)
    } finally {
      setLocating(false)
    }
  }

  const openDentist = (id: string) => router.push({ pathname: '/dentist/[id]', params: { id } })

  const clearNear = () => {
    setNear(null)
    setSort('default')
  }

  const header = (
    <View style={styles.header}>
      <Pressable
        onPress={() => setChoosingCity(true)}
        style={styles.city}
        accessibilityRole="button"
        accessibilityLabel={`${copy.city.label}: ${cityName ?? copy.cabinet.clinic.defaultCity}`}
        testID="city-picker"
      >
        <Text style={styles.cityLabel}>{copy.city.label}</Text>
        <Text style={styles.cityName}>{cityName ?? copy.cabinet.clinic.defaultCity} ▾</Text>
      </Pressable>
      <TextInput
        style={styles.input}
        value={input}
        onChangeText={setInput}
        onSubmitEditing={() => {
          setFilter(null)
          setQuery(input.trim())
        }}
        placeholder={text.placeholder}
        placeholderTextColor={colors.inkFaint}
        returnKeyType="search"
        testID="search-input"
        accessibilityLabel={text.placeholder}
      />

      {filter || query ? (
        <View style={styles.active}>
          <Text style={styles.activeText}>{filter?.label ?? query}</Text>
          <Pressable onPress={() => pick(null)} accessibilityRole="button" hitSlop={8}>
            <Text style={styles.clear}>{text.clear}</Text>
          </Pressable>
        </View>
      ) : (
        <>
          <Text style={styles.label}>{text.problemsHeading}</Text>
          <View style={styles.problems}>
            {filters.map((item) => (
              <Pressable key={item.label} style={styles.problem} onPress={() => pick(item)} accessibilityRole="button">
                <Text style={styles.problemText}>{item.label}</Text>
              </Pressable>
            ))}
          </View>
        </>
      )}

      <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.sorts}>
        <Pressable
          onPress={near ? clearNear : locate}
          disabled={locating}
          style={[styles.sort, near && styles.sortActive]}
          accessibilityRole="button"
          accessibilityState={{ selected: !!near, busy: locating }}
          testID="sort-near"
        >
          <Text style={[styles.sortText, near && styles.sortTextActive]}>
            {locating ? text.locating : near ? `${text.near} ×` : text.near}
          </Text>
        </Pressable>
        {SORTS.filter((value) => (near ? value !== 'default' : value !== 'distance')).map((value) => (
          <Pressable
            key={value}
            onPress={() => setSort(value)}
            style={[styles.sort, sort === value && styles.sortActive]}
            accessibilityRole="button"
            accessibilityState={{ selected: sort === value }}
          >
            <Text style={[styles.sortText, sort === value && styles.sortTextActive]}>{text.sorts[value]}</Text>
          </Pressable>
        ))}
      </ScrollView>
      {nearError ? <Text style={styles.faint}>{nearError}</Text> : null}
      {listing.data ? <Text style={styles.faint}>{text.found(total)}</Text> : null}
    </View>
  )

  return (
    <>
      <Tabs.Screen options={{ headerTitle: text.title }} />
      <FlatList
        data={cards}
        keyExtractor={(card) => card.id}
        contentContainerStyle={styles.list}
        ListHeaderComponent={header}
        refreshControl={refreshControl}
        renderItem={({ item }) => (
          // The card is not one accessibility element: VoiceOver reaches the
          // name, the clinic, the map and each time on its own.
          <Pressable accessible={false} onPress={() => openDentist(item.id)} testID="dentist-card">
            <DentistCard
              card={item}
              onOpen={() => openDentist(item.id)}
              procedure={filter?.serviceSlug ? filter.label : undefined}
              onSlot={(at) => {
                if (!item.clinic) return
                track('slot_opened')
                router.push({
                  pathname: '/book',
                  params: { dentistId: item.id, clinicId: item.clinic.id, at, dentistName: item.fullName, clinicName: item.clinic.name },
                })
              }}
            />
          </Pressable>
        )}
        onEndReached={() => listing.hasNextPage && !listing.isFetchingNextPage && listing.fetchNextPage()}
        onEndReachedThreshold={0.5}
        ListEmptyComponent={loading ? undefined : failed ? <LoadFailed onRetry={retry} /> : <Text style={styles.empty}>{text.empty}</Text>}
        ListFooterComponent={loading ? <ActivityIndicator color={colors.pine} style={styles.spinner} /> : undefined}
        keyboardShouldPersistTaps="handled"
      />
      <Modal visible={choosingCity} transparent animationType="fade" onRequestClose={() => setChoosingCity(false)}>
        <View style={styles.backdrop}>
          <Pressable style={styles.scrim} onPress={() => setChoosingCity(false)} accessibilityRole="button" accessibilityLabel={copy.telegramCancel} />
          <View style={styles.sheet}>
            <Text style={styles.sheetTitle}>{copy.city.title}</Text>
            {cities.map((city) => (
              <Pressable
                key={city.slug}
                onPress={() => {
                  choose(city.slug)
                  setChoosingCity(false)
                }}
                style={[styles.cityOption, city.slug === citySlug && styles.cityOptionOn]}
                accessibilityRole="radio"
                accessibilityState={{ checked: city.slug === citySlug }}
                testID={`city-${city.slug}`}
              >
                <Text style={[styles.cityOptionText, city.slug === citySlug && styles.sortTextActive]}>{city.name}</Text>
              </Pressable>
            ))}
          </View>
        </View>
      </Modal>
    </>
  )
}

const styles = StyleSheet.create({
  list: { padding: space(4), gap: space(3), paddingBottom: space(10) },
  header: { gap: space(3), marginBottom: space(1) },
  city: { flexDirection: 'row', alignItems: 'baseline', gap: space(2), alignSelf: 'flex-start' },
  cityLabel: { fontSize: 14, color: colors.inkFaint },
  cityName: { fontSize: 16, fontWeight: '600', color: colors.pineStrong },
  backdrop: { flex: 1, justifyContent: 'center', padding: space(6) },
  scrim: { ...StyleSheet.absoluteFill, backgroundColor: colors.ink, opacity: 0.4 },
  sheet: { padding: space(4), gap: space(2), borderRadius: radius.lg, backgroundColor: colors.surface },
  sheetTitle: { fontSize: 18, fontWeight: '600', color: colors.ink, marginBottom: space(1) },
  cityOption: { padding: space(3), borderWidth: 1, borderColor: colors.line, borderRadius: radius.md },
  cityOptionOn: { borderColor: colors.pine, backgroundColor: colors.pineTint },
  cityOptionText: { fontSize: 16, color: colors.ink },
  input: {
    minHeight: 48, paddingVertical: space(2),
    paddingHorizontal: space(4),
    borderWidth: 1,
    borderColor: colors.lineStrong,
    borderRadius: radius.md,
    backgroundColor: colors.surface,
    fontSize: 16,
    color: colors.ink,
  },
  label: { fontSize: 14, color: colors.inkSoft },
  problems: { flexDirection: 'row', flexWrap: 'wrap', gap: space(2) },
  problem: { paddingHorizontal: space(3.5), paddingVertical: space(2.5), borderWidth: 1, borderColor: colors.line, borderRadius: radius.md, backgroundColor: colors.surface },
  problemText: { fontSize: 14, fontWeight: '500', color: colors.ink },
  active: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', padding: space(3), borderRadius: radius.md, backgroundColor: colors.pineTint },
  activeText: { fontSize: 15, fontWeight: '600', color: colors.pineStrong },
  clear: { fontSize: 14, color: colors.pine },
  sorts: { gap: space(2) },
  sort: { paddingHorizontal: space(3), paddingVertical: space(1.5), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg },
  sortActive: { borderColor: colors.pine, backgroundColor: colors.pineTint },
  sortText: { fontSize: 13, color: colors.inkSoft },
  sortTextActive: { color: colors.pineStrong, fontWeight: '600' },
  faint: { fontSize: 13, color: colors.inkFaint },
  empty: { textAlign: 'center', marginTop: space(10), color: colors.inkSoft },
  spinner: { marginVertical: space(4) },
})
