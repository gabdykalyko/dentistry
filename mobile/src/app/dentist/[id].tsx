import { Stack, router, useLocalSearchParams } from 'expo-router'
import { useQueries } from '@tanstack/react-query'
import { useState } from 'react'
import { ActivityIndicator, Image, Linking, Pressable, ScrollView, StyleSheet, Text, View } from 'react-native'

import { LoadFailed } from '@/components/LoadFailed'
import { NotFound } from '@/components/NotFound'
import { useStackedRow } from '@/lib/large-text'
import { graphql } from '@/api/client'
import { keys, useGraphQL } from '@/api/query'
import { AVAILABLE_SLOTS, DENTIST_DETAIL } from '@/api/documents'
import type {
  AvailableSlotsQuery,
  AvailableSlotsQueryVariables,
  DentistDetailQuery,
  DentistDetailQueryVariables,
} from '@/api/generated/types'
import { Portrait } from '@/components/Portrait'
import { photoLayout } from '@/lib/photos'
import { capitalizeFirst, formatDay, formatMoney, formatRating, formatTime } from '@/lib/format'
import { clinicMapUrl } from '@/lib/maps'
import { freshness } from '@/lib/freshness'
import { useSession } from '@/lib/session'
import { track } from '@/lib/track'
import { colors, radius, space } from '@/lib/theme'

type Detail = NonNullable<DentistDetailQuery['dentistDetail']>

const money = formatMoney

// The booking horizon (SlotFinder::HORIZON_DAYS on the server).
const HORIZON_DAYS = 60

// Everything a patient decides by, in the order they decide: who, where and
// when, what their work looks like, what other patients say.
export default function DentistScreen() {
  const { id } = useLocalSearchParams<{ id: string }>()
  const { copy, locale } = useSession()
  const query = useGraphQL<DentistDetailQuery, DentistDetailQueryVariables>(keys.dentist(id), DENTIST_DETAIL, { id }, { refetchOnMount: 'always' })
  const detail: Detail | null = query.data?.dentistDetail ?? null
  // A clinic's two months of free days, once asked for; the page itself carries a week.
  const [monthAsked, setMonthAsked] = useState<string[]>([])
  const months = useQueries({
    queries: monthAsked.map((clinicId) => {
      const variables = { dentistProfileId: id, clinicId, days: HORIZON_DAYS }
      return {
        queryKey: [...keys.slots(id, clinicId), variables],
        queryFn: () => graphql<AvailableSlotsQuery, AvailableSlotsQueryVariables>(AVAILABLE_SLOTS, variables),
        refetchOnMount: 'always' as const,
      }
    }),
  })
  const month: Record<string, AvailableSlotsQuery['availableSlots']> = {}
  let loadingMonth: string | null = null
  monthAsked.forEach((clinicId, index) => {
    const result = months[index]
    if (result?.data) month[clinicId] = result.data.availableSlots
    else if (result?.isFetching) loadingMonth = clinicId
  })
  // One day's times at a time: every day at once pushed the work and the
  // reviews several screens down.
  const [stackedRow, stackedText] = useStackedRow()
  const [chosenDay, setChosenDay] = useState<Record<string, string>>({})
  const loadMonth = (clinicId: string) => setMonthAsked((asked) => (asked.includes(clinicId) ? asked : [...asked, clinicId]))
  const text = copy.dentistPage

  if (!detail) {
    // The server answered and has no such dentist.
    if (query.isSuccess && query.isFetchedAfterMount) return <NotFound />
    return (
      <>
        <Stack.Screen options={{ title: text.title }} />
        {query.isError && !query.isFetching ? (
          <LoadFailed onRetry={() => void query.refetch()} />
        ) : (
          <ActivityIndicator color={colors.pine} style={styles.spinner} />
        )}
      </>
    )
  }

  const times = freshness({ answered: query.isFetchedAfterMount, failed: query.isError || months.some((result) => result.isError) })
  const refresh = () => {
    void query.refetch()
    months.forEach((result) => void result.refetch())
  }

  const day = (iso: string) => capitalizeFirst(formatDay(iso, locale, { weekday: true, month: 'short' }))

  const facts = [
    detail.specializations.join(', '),
    detail.yearsOfExperience ? copy.search.experience(detail.yearsOfExperience) : null,
  ]
    .filter(Boolean)
    .join(' · ')

  return (
    <ScrollView contentContainerStyle={styles.screen}>
      <Stack.Screen options={{ title: detail.fullName }} />

      <View style={[styles.who, stackedRow]}>
        <Portrait url={detail.photoUrl} name={detail.fullName} size={96} rounded={20} />
        <View style={[styles.whoText, stackedText]}>
          <Text style={styles.name}>{detail.fullName}</Text>
          {facts ? <Text style={styles.soft}>{facts}</Text> : null}
        </View>
      </View>
      <View style={styles.row}>
        {detail.ratingAverage && detail.reviewsCount ? (
          <Text style={styles.rating}>
            ★ {formatRating(detail.ratingAverage)} <Text style={styles.faint}>· {copy.search.reviews(detail.reviewsCount)}</Text>
          </Text>
        ) : null}
        {detail.cases.length ? <Text style={styles.link}>{copy.search.cases(detail.cases.length)}</Text> : null}
      </View>
      {detail.documentsVerified ? <Text style={styles.verified}>✓ {copy.search.verified}</Text> : null}

      {detail.bio ? (
        <>
          <Text style={styles.heading}>{text.about}</Text>
          <Text style={styles.body}>{detail.bio}</Text>
        </>
      ) : null}

      <Text style={styles.heading}>{text.clinics}</Text>
      {times === 'stale' ? (
        <View style={styles.stale} accessibilityLiveRegion="polite">
          <Text style={styles.staleText}>{text.stale}</Text>
          <Pressable onPress={refresh} accessibilityRole="button" hitSlop={12} testID="stale-retry">
            <Text style={styles.moreDates}>{copy.retry}</Text>
          </Pressable>
        </View>
      ) : null}
      {detail.clinics.map((clinic) => (
        <View key={clinic.id} style={styles.card}>
          <Pressable
            onPress={() => router.push({ pathname: '/clinic/[id]', params: { id: clinic.id } })}
            accessibilityRole="link"
            testID="clinic-link"
          >
            <Text style={styles.cardTitle}>{clinic.name} ›</Text>
          </Pressable>
          <Text style={styles.faint}>{[clinic.address, clinic.district].filter(Boolean).join(', ')}</Text>
          <Pressable onPress={() => Linking.openURL(clinicMapUrl(clinic))} accessibilityRole="link" hitSlop={6}>
            <Text style={styles.mapLink}>{text.onMap}</Text>
          </Pressable>
          {clinic.consultationPrice ? (
            <Text style={styles.body}>
              {text.visit}: {money(clinic.consultationPrice)}
            </Text>
          ) : null}
          {clinic.hasSchedule ? (
            <DayTimes
              disabled={times !== 'fresh'}
              days={month[clinic.id] ?? clinic.slots}
              chosen={chosenDay[clinic.id]}
              hasMore={!month[clinic.id] && clinic.moreTimesOn.includes(chosenDay[clinic.id] ?? clinic.slots[0]?.date)}
              moreLabel={loadingMonth === clinic.id ? text.loadingDates : text.moreTimes}
              onMore={() => loadMonth(clinic.id)}
              onChoose={(date) => setChosenDay((current) => ({ ...current, [clinic.id]: date }))}
              dayLabel={day}
              bookLabel={text.book}
              onBook={(iso) => {
                track('slot_opened')
                router.push({
                  pathname: '/book',
                  params: { dentistId: detail.id, clinicId: clinic.id, at: iso, dentistName: detail.fullName, clinicName: clinic.name },
                })
              }}
            />
          ) : (
            <Text style={styles.faint}>{text.noSchedule}</Text>
          )}
          {clinic.hasSchedule && !month[clinic.id] ? (
            <Pressable onPress={() => loadMonth(clinic.id)} disabled={loadingMonth === clinic.id} accessibilityRole="button">
              <Text style={styles.moreDates}>{loadingMonth === clinic.id ? text.loadingDates : text.moreDates}</Text>
            </Pressable>
          ) : null}
        </View>
      ))}

      {detail.cases.length ? <Text style={styles.heading}>{text.cases}</Text> : null}
      {detail.cases.map((item) => {
        const layout = photoLayout(item.photos)
        const facts = [
          item.visitsCount ? text.visits(item.visitsCount) : null,
          item.priceFrom ? `${copy.search.from} ${money(item.priceFrom)}` : null,
        ]
          .filter(Boolean)
          .join(' · ')
        return (
          <View key={item.id} style={styles.card}>
            <Text style={styles.cardTitle}>{item.title}</Text>
            {item.procedureName ? <Text style={styles.link}>{item.procedureName}</Text> : null}
            {layout.comparisons.map(({ view, before, after }) => (
              <View key={view} style={styles.pairBlock}>
                <View style={styles.pair}>
                  {[before, after].map((photo) => (
                    <Pressable key={photo.thumbUrl} style={styles.pairItem} onPress={() => Linking.openURL(photo.largeUrl)} accessibilityRole="imagebutton">
                      <Image source={{ uri: photo.thumbUrl }} style={styles.pairImage} accessibilityLabel={`${copy.stages[photo.stage]}, ${copy.views[view]}`} />
                      <Text style={styles.pairLabel}>{copy.stages[photo.stage]}</Text>
                    </Pressable>
                  ))}
                </View>
                <Text style={styles.faint}>{copy.views[view]}</Text>
              </View>
            ))}
            {[
              [layout.during, text.during],
              [layout.rest, text.more],
            ].map(([photos, heading]) =>
              (photos as typeof item.photos).length ? (
                <View key={heading as string} style={styles.stripBlock}>
                  <Text style={styles.faint}>{heading as string}</Text>
                  <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.strip}>
                    {(photos as typeof item.photos).map((photo) => (
                      <Pressable key={photo.thumbUrl} onPress={() => Linking.openURL(photo.largeUrl)} accessibilityRole="imagebutton">
                        <Image source={{ uri: photo.thumbUrl }} style={styles.stripImage} accessibilityLabel={`${copy.stages[photo.stage]}, ${copy.views[photo.view]}`} />
                      </Pressable>
                    ))}
                  </ScrollView>
                </View>
              ) : null,
            )}
            {item.credit ? (
              <View>
                <Text style={styles.faint}>{`${text.credit.notice}. ${text.credit.authors}: ${item.credit.authors}. ${text.credit.cropped}.`}</Text>
                <Text style={styles.link} accessibilityRole="link" onPress={() => Linking.openURL(item.credit!.url)}>
                  {item.credit.article}
                </Text>
                <Text style={styles.link} accessibilityRole="link" onPress={() => Linking.openURL(item.credit!.licenceUrl)}>
                  {item.credit.licence}
                </Text>
              </View>
            ) : null}
            {item.description ? <Text style={styles.body}>{item.description}</Text> : null}
            {facts ? <Text style={styles.faint}>{facts}</Text> : null}
            <Pressable
              onPress={() => router.push({ pathname: '/report-case', params: { caseId: item.id, title: item.title } })}
              accessibilityRole="button"
              hitSlop={8}
              style={styles.report}
              testID="case-report"
            >
              <Text style={styles.reportText}>{copy.reportCase.link}</Text>
            </Pressable>
          </View>
        )
      })}

      <Text style={styles.heading}>{text.reviews}</Text>
      <Text style={styles.faint}>{text.trust}</Text>
      {detail.tagCounts.length ? (
        <View style={styles.tags}>
          {detail.tagCounts.map(({ tag, count }) => (
            <Text key={tag} style={styles.tag}>
              {copy.profile.tags[tag] ?? tag} <Text style={styles.faint}>{count}</Text>
            </Text>
          ))}
        </View>
      ) : null}
      {detail.reviews.length ? (
        detail.reviews.map((review) => (
          <View key={review.id} style={styles.card}>
            <Text style={styles.rating}>
              {'★'.repeat(review.rating)}
              <Text style={styles.faint}>
                {'  '}
                {review.authorName}
              </Text>
            </Text>
            {review.tags.length ? (
              <Text style={styles.faint}>{review.tags.map((tag) => copy.profile.tags[tag] ?? tag).join(' · ')}</Text>
            ) : null}
            {review.body ? <Text style={styles.body}>{review.body}</Text> : null}
            <Pressable
              onPress={() => router.push({ pathname: '/report-review', params: { reviewId: review.id, author: review.authorName } })}
              accessibilityRole="button"
              hitSlop={8}
              style={styles.report}
              testID="review-report"
            >
              <Text style={styles.reportText}>{copy.reportReview.link}</Text>
            </Pressable>
          </View>
        ))
      ) : (
        <Text style={styles.soft}>{text.noReviews}</Text>
      )}
    </ScrollView>
  )
}

function DayTimes({
  days,
  chosen,
  onChoose,
  dayLabel,
  bookLabel,
  onBook,
  hasMore,
  moreLabel,
  onMore,
  disabled,
}: {
  days: AvailableSlotsQuery['availableSlots']
  chosen: string | undefined
  onChoose: (date: string) => void
  dayLabel: (iso: string) => string
  bookLabel: string
  onBook: (at: string) => void
  // The chosen day lists only its first times so far.
  hasMore: boolean
  moreLabel: string
  onMore: () => void
  // Times not confirmed by the server are shown, not booked.
  disabled: boolean
}) {
  const shown = days.find((slotDay) => slotDay.date === chosen) ?? days[0]
  if (!shown) return null

  return (
    <View style={styles.slotDay}>
      <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.days}>
        {days.map((slotDay) => (
          <Pressable
            key={slotDay.date}
            onPress={() => onChoose(slotDay.date)}
            style={[styles.day, slotDay.date === shown.date && styles.dayOn]}
            accessibilityRole="button"
            accessibilityState={{ selected: slotDay.date === shown.date }}
            testID="slot-day"
          >
            <Text style={[styles.dayText, slotDay.date === shown.date && styles.dayTextOn]}>{dayLabel(slotDay.date)}</Text>
          </Pressable>
        ))}
      </ScrollView>
      <View style={styles.slots}>
        {shown.times.map((iso) => (
          <Pressable
            key={iso}
            onPress={() => onBook(iso)}
            disabled={disabled}
            accessibilityState={{ disabled }}
            accessibilityRole="button"
            accessibilityLabel={`${bookLabel} ${dayLabel(shown.date)} ${formatTime(iso)}`}
            testID="slot"
          >
            <Text style={[styles.slot, disabled && styles.slotOff]}>{formatTime(iso)}</Text>
          </Pressable>
        ))}
        {hasMore ? (
          <Pressable onPress={onMore} accessibilityRole="button" hitSlop={6} testID="slot-more">
            <Text style={styles.moreTimes}>{moreLabel}</Text>
          </Pressable>
        ) : null}
      </View>
    </View>
  )
}

const styles = StyleSheet.create({
  days: { gap: space(2) },
  day: { paddingHorizontal: space(3), paddingVertical: space(2), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg },
  dayOn: { borderColor: colors.pine, backgroundColor: colors.pineTint },
  dayText: { fontSize: 13, color: colors.inkSoft },
  moreTimes: { paddingHorizontal: space(2.5), paddingVertical: space(1), fontSize: 14, fontWeight: '600', color: colors.pine },
  dayTextOn: { color: colors.pineStrong, fontWeight: '600' },
  spinner: { marginTop: space(16) },
  screen: { padding: space(5), gap: space(2.5), paddingBottom: space(12) },
  who: { flexDirection: 'row', gap: space(4), alignItems: 'center' },
  whoText: { flex: 1, gap: space(1) },
  name: { fontSize: 26, fontWeight: '600', color: colors.ink },
  soft: { fontSize: 15, color: colors.inkSoft },
  faint: { fontSize: 13, color: colors.inkFaint },
  row: { flexDirection: 'row', gap: space(4), alignItems: 'center' },
  rating: { fontSize: 15, color: colors.warn, fontWeight: '600' },
  link: { fontSize: 14, color: colors.pine },
  verified: { fontSize: 14, color: colors.pineStrong },
  heading: { marginTop: space(5), fontSize: 20, fontWeight: '600', color: colors.ink },
  body: { fontSize: 15, color: colors.ink, lineHeight: 22 },
  card: { padding: space(4), gap: space(2), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, backgroundColor: colors.surface },
  cardTitle: { fontSize: 16, fontWeight: '600', color: colors.ink },
  slotDay: { gap: space(1) },
  mapLink: { fontSize: 13, color: colors.inkFaint, textDecorationLine: 'underline' },
  report: { alignSelf: 'flex-end' },
  reportText: { fontSize: 12, color: colors.inkFaint },
  moreDates: { fontSize: 14, fontWeight: '500', color: colors.pine, paddingTop: space(1) },
  slots: { flexDirection: 'row', flexWrap: 'wrap', gap: space(1.5) },
  slot: { overflow: 'hidden', paddingHorizontal: space(2.5), paddingVertical: space(1), borderWidth: 1, borderColor: colors.pine, borderRadius: radius.sm, fontSize: 14, color: colors.pineStrong },
  slotOff: { borderColor: colors.line, color: colors.inkFaint },
  stale: { gap: space(2), padding: space(3), borderRadius: radius.md, backgroundColor: colors.warnTint },
  staleText: { fontSize: 14, lineHeight: 20, color: colors.warn },
  pairBlock: { gap: space(1) },
  pair: { flexDirection: 'row', gap: space(2) },
  pairItem: { flex: 1 },
  pairImage: { width: '100%', aspectRatio: 4 / 3, borderRadius: radius.md, backgroundColor: colors.sand },
  pairLabel: { position: 'absolute', top: space(2), left: space(2), overflow: 'hidden', paddingHorizontal: space(2), paddingVertical: space(0.5), borderRadius: radius.lg, backgroundColor: colors.surface, fontSize: 12, color: colors.ink },
  stripBlock: { gap: space(1) },
  strip: { gap: space(2) },
  stripImage: { width: 120, height: 90, borderRadius: radius.md, backgroundColor: colors.sand },
  tags: { flexDirection: 'row', flexWrap: 'wrap', gap: space(2) },
  tag: { paddingHorizontal: space(3), paddingVertical: space(1.5), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, fontSize: 14, color: colors.ink },
})
