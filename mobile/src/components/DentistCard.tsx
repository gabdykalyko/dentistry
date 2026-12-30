import { router } from 'expo-router'
import { useState } from 'react'
import { ActivityIndicator, Linking, Pressable, StyleSheet, Text, View } from 'react-native'

import { useStackedRow } from '@/lib/large-text'
import { graphql } from '@/api/client'
import { DatePrompt } from '@/components/DateInput'
import { Portrait } from '@/components/Portrait'
import { keys, queryClient } from '@/api/query'
import { AVAILABLE_SLOTS } from '@/api/documents'
import type { AvailableSlotsQuery, AvailableSlotsQueryVariables, DentistCardsQuery } from '@/api/generated/types'
import { capitalizeFirst, formatDay, formatMoney, formatRating, formatTime } from '@/lib/format'
import { clinicMapUrl } from '@/lib/maps'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

export type Card = DentistCardsQuery['dentistCards']['cards'][number]
type SlotDay = Card['slots'][number]

// The server's booking horizon (SlotFinder::HORIZON_DAYS); it clamps anyway.
const HORIZON_DAYS = 60
const DAYS_SHOWN = 3
const TIMES_SHOWN = 4

const isoDate = (date: Date) =>
  `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`
const dayAfter = (iso: string) => {
  const [year, month, day] = iso.split('-').map(Number)
  return isoDate(new Date(year, month - 1, day + 1))
}

// The site's listing card, for a phone: who, how they are rated, the price,
// where, and the next free times there.
export function DentistCard({
  card,
  procedure,
  onSlot,
  onOpen,
}: {
  card: Card
  procedure?: string
  // A tapped time, to book it straight from the list.
  onSlot?: (at: string) => void
  // The name leads to the dentist's page.
  onOpen: () => void
}) {
  const { copy, locale } = useSession()
  const text = copy.search
  const [stackedRow, stackedText] = useStackedRow()

  // The card's days of free time, paged like the site's: the next days that
  // have something free, or from a picked date. `history` is where the earlier
  // pages started, so "‹" goes back exactly.
  const [days, setDays] = useState<SlotDay[]>(card.slots)
  const [history, setHistory] = useState<(string | null)[]>([])
  const [current, setCurrent] = useState<string | null>(null)
  const [loading, setLoading] = useState(false)
  const [picking, setPicking] = useState(false)
  const [exhausted, setExhausted] = useState(false)

  // New times from the server (a pull to refresh) replace the pages turned here.
  const [given, setGiven] = useState(card.slots)
  if (given !== card.slots) {
    setGiven(card.slots)
    setDays(card.slots)
    setHistory([])
    setCurrent(null)
    setExhausted(false)
  }

  const show = async (from: string | null, back = false) => {
    if (!card.clinic) return
    setLoading(true)
    try {
      const variables = { dentistProfileId: card.id, clinicId: card.clinic.id, days: DAYS_SHOWN, from: from ?? undefined }
      const data = await queryClient.fetchQuery({
        queryKey: [...keys.slots(card.id, card.clinic.id), variables],
        queryFn: () => graphql<AvailableSlotsQuery, AvailableSlotsQueryVariables>(AVAILABLE_SLOTS, variables),
      })
      setHistory((stack) => (back ? stack.slice(0, -1) : [...stack, current]))
      setCurrent(from)
      setDays(data.availableSlots.map((day) => ({ ...day, times: day.times.slice(0, TIMES_SHOWN) })))
      setExhausted(data.availableSlots.length < DAYS_SHOWN)
    } catch {
      // Keep what is on screen; its times still book.
    } finally {
      setLoading(false)
    }
  }

  const next = () => {
    const last = days[days.length - 1]?.date
    void show(last ? dayAfter(last) : isoDate(new Date()))
  }
  const back = () => void show(history[history.length - 1] ?? null, true)
  const pick = (date?: Date) => {
    setPicking(false)
    if (date) void show(isoDate(date))
  }

  const dayLabel = (iso: string) => {
    const today = new Date()
    const day = new Date(`${iso}T12:00:00`)
    const diff = Math.round((day.setHours(0, 0, 0, 0) - today.setHours(0, 0, 0, 0)) / 86_400_000)
    if (diff === 0) return text.today
    if (diff === 1) return text.tomorrow
    return capitalizeFirst(formatDay(iso, locale, { weekday: true }))
  }
  const time = formatTime

  const facts = [card.specializations.join(', '), card.yearsOfExperience ? text.experience(card.yearsOfExperience) : null]
    .filter(Boolean)
    .join(' · ')

  return (
    <View style={styles.card}>
      <View style={[styles.who, stackedRow]}>
        <Portrait url={card.photoUrl} name={card.fullName} size={56} />
        <View style={[styles.whoText, stackedText]}>
          <Pressable onPress={onOpen} accessibilityRole="link" hitSlop={8} testID="dentist-name">
            <Text style={styles.name}>{card.fullName}</Text>
          </Pressable>
          {facts ? <Text style={styles.soft}>{facts}</Text> : null}
        </View>
      </View>

      <View style={styles.line}>
        {card.ratingAverage && card.reviewsCount ? (
          <Text style={styles.rating}>
            ★ {formatRating(card.ratingAverage)} <Text style={styles.faint}>· {text.reviews(card.reviewsCount)}</Text>
          </Text>
        ) : (
          <Text style={styles.faint}>{text.noReviews}</Text>
        )}
        {card.casesCount ? <Text style={styles.cases}>{text.cases(card.casesCount)}</Text> : null}
      </View>
      {card.documentsVerified ? <Text style={styles.verified}>✓ {text.verified}</Text> : null}

      {card.priceFrom ? (
        <Text style={styles.price}>
          <Text style={styles.soft}>{procedure ?? text.visit} </Text>
          {text.from === 'от' ? `${text.from} ${formatMoney(card.priceFrom)}` : `${formatMoney(card.priceFrom)} ${text.from}`}
        </Text>
      ) : null}

      {card.clinic ? (
        <View style={styles.clinic}>
          <Pressable
            onPress={() => card.clinic && router.push({ pathname: '/clinic/[id]', params: { id: card.clinic.id } })}
            accessibilityRole="link"
            hitSlop={4}
          >
            <Text style={styles.clinicName}>{card.clinic.name} ›</Text>
          </Pressable>
          <Text style={styles.faint}>{[card.clinic.address, card.clinic.district].filter(Boolean).join(', ')}</Text>
          <View style={styles.line}>
            {card.distanceKm != null ? <Text style={styles.distance}>{text.distance(card.distanceKm)}</Text> : null}
            <Pressable
              onPress={() => card.clinic && Linking.openURL(clinicMapUrl(card.clinic))}
              accessibilityRole="link"
              hitSlop={6}
            >
              <Text style={styles.mapLink}>{text.onMap}</Text>
            </Pressable>
          </View>
        </View>
      ) : null}

      {card.clinic && card.slots.length ? (
        <View style={styles.pager}>
          <Pressable onPress={back} disabled={loading || history.length === 0} hitSlop={8} accessibilityRole="button"
            accessibilityLabel={text.earlier}>
            <Text style={[styles.arrow, history.length === 0 && styles.arrowOff]}>‹</Text>
          </Pressable>
          <Pressable onPress={() => setPicking(true)} disabled={loading} hitSlop={6} accessibilityRole="button">
            <Text style={styles.pickDate}>{loading ? '…' : text.pickDate}</Text>
          </Pressable>
          <Pressable onPress={next} disabled={loading || exhausted} hitSlop={8} accessibilityRole="button"
            accessibilityLabel={text.later}>
            <Text style={[styles.arrow, exhausted && styles.arrowOff]}>›</Text>
          </Pressable>
        </View>
      ) : null}
      {picking ? (
        <DatePrompt
          minimum={new Date()}
          maximum={new Date(Date.now() + HORIZON_DAYS * 86_400_000)}
          locale={locale}
          onPick={pick}
        />
      ) : null}
      {loading && !days.length ? <ActivityIndicator color={colors.pine} /> : null}

      {days.length ? (
        <View style={styles.slots}>
          {days.map((day) => (
            <View key={day.date} style={styles.slotDay}>
              <Text style={styles.slotDate}>{dayLabel(day.date)}</Text>
              <View style={styles.slotTimes}>
                {day.times.map((iso) => (
                  <Pressable key={iso} onPress={() => onSlot?.(iso)} accessibilityRole="button" hitSlop={4}>
                    <Text style={styles.slot}>{time(iso)}</Text>
                  </Pressable>
                ))}
              </View>
            </View>
          ))}
        </View>
      ) : (
        <Text style={styles.faint}>{text.noSlots}</Text>
      )}
    </View>
  )
}

const styles = StyleSheet.create({
  pager: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', marginTop: space(1) },
  arrow: { fontSize: 22, lineHeight: 24, color: colors.pine, paddingHorizontal: space(2) },
  arrowOff: { color: colors.line },
  pickDate: { fontSize: 13, color: colors.inkSoft, textDecorationLine: 'underline' },
  card: { padding: space(4), gap: space(1.5), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, backgroundColor: colors.surface },
  who: { flexDirection: 'row', gap: space(3), alignItems: 'center' },
  whoText: { flex: 1, gap: space(0.5) },
  name: { fontSize: 18, fontWeight: '600', color: colors.ink },
  soft: { fontSize: 14, color: colors.inkSoft },
  faint: { fontSize: 13, color: colors.inkFaint },
  line: { flexDirection: 'row', flexWrap: 'wrap', gap: space(3), alignItems: 'center' },
  rating: { fontSize: 14, color: colors.warn, fontWeight: '600' },
  cases: { fontSize: 13, color: colors.pine },
  verified: { fontSize: 13, color: colors.pineStrong },
  price: { marginTop: space(1), fontSize: 17, fontWeight: '600', color: colors.ink },
  clinic: { marginTop: space(1), paddingTop: space(2), borderTopWidth: 1, borderTopColor: colors.line, gap: space(0.5) },
  clinicName: { fontSize: 14, fontWeight: '500', color: colors.ink },
  distance: { fontSize: 13, fontWeight: '500', color: colors.ink },
  mapLink: { fontSize: 13, color: colors.inkFaint, textDecorationLine: 'underline' },
  slots: { marginTop: space(2), gap: space(2) },
  slotDay: { gap: space(1) },
  slotDate: { fontSize: 12, color: colors.inkFaint },
  slotTimes: { flexDirection: 'row', flexWrap: 'wrap', gap: space(1.5) },
  slot: {
    overflow: 'hidden',
    paddingHorizontal: space(2.5),
    paddingVertical: space(1),
    borderWidth: 1,
    borderColor: colors.pine,
    borderRadius: radius.sm,
    fontSize: 14,
    color: colors.pineStrong,
  },
})
