import { Linking, Pressable, StyleSheet, Text, View } from 'react-native'

import type { DentistCardsQuery } from '@/api/generated/types'
import { formatDay, formatMoney, formatTime } from '@/lib/format'
import { clinicMapUrl } from '@/lib/maps'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

export type Card = DentistCardsQuery['dentistCards']['cards'][number]

// The site's listing card, for a phone: who, how they are rated, the price,
// where, and the next free times there.
export function DentistCard({
  card,
  procedure,
  onSlot,
}: {
  card: Card
  procedure?: string
  // A tapped time, to book it straight from the list.
  onSlot?: (at: string) => void
}) {
  const { copy, locale } = useSession()
  const text = copy.search

  const dayLabel = (iso: string) => {
    const today = new Date()
    const day = new Date(`${iso}T12:00:00`)
    const diff = Math.round((day.setHours(0, 0, 0, 0) - today.setHours(0, 0, 0, 0)) / 86_400_000)
    if (diff === 0) return text.today
    if (diff === 1) return text.tomorrow
    return formatDay(iso, locale, { weekday: true })
  }
  const time = formatTime

  const facts = [card.specializations.join(', '), card.yearsOfExperience ? text.experience(card.yearsOfExperience) : null]
    .filter(Boolean)
    .join(' · ')

  return (
    <View style={styles.card}>
      <Text style={styles.name}>{card.fullName}</Text>
      {facts ? <Text style={styles.soft}>{facts}</Text> : null}

      <View style={styles.line}>
        {card.ratingAverage && card.reviewsCount ? (
          <Text style={styles.rating}>
            ★ {card.ratingAverage.toFixed(1)} <Text style={styles.faint}>· {text.reviews(card.reviewsCount)}</Text>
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
          <Text style={styles.clinicName}>{card.clinic.name}</Text>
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

      {card.slots.length ? (
        <View style={styles.slots}>
          {card.slots.map((day) => (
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
  card: { padding: space(4), gap: space(1.5), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, backgroundColor: colors.surface },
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
  slotDate: { fontSize: 12, color: colors.inkFaint, textTransform: 'capitalize' },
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
