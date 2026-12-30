import { Stack, router, useLocalSearchParams } from 'expo-router'
import { ActivityIndicator, Image, Linking, Pressable, ScrollView, StyleSheet, Text, View } from 'react-native'

import { useStackedRow } from '@/lib/large-text'
import { keys, useGraphQL } from '@/api/query'
import { CLINIC_DETAIL } from '@/api/documents'
import type { ClinicDetailQuery, ClinicDetailQueryVariables } from '@/api/generated/types'
import { Portrait } from '@/components/Portrait'
import { capitalizeFirst, formatDay, formatMoney, formatRating, formatTime, priceLine } from '@/lib/format'
import { weekHours } from '@/lib/hours'
import { clinicMapUrl } from '@/lib/maps'
import { useSession } from '@/lib/session'
import { track } from '@/lib/track'
import { whatsappUrl } from '@/lib/whatsapp'
import { colors, radius, space } from '@/lib/theme'

type Clinic = NonNullable<ClinicDetailQuery['clinicDetail']>

const TIMES_SHOWN = 4

// A clinic's page, the site's /clinic/:id for a phone: where it is and how to
// reach it, when it is open, what it costs, its dentists with their next free
// times (they book from here), and what patients say about it.
export default function ClinicScreen() {
  const { id } = useLocalSearchParams<{ id: string }>()
  const { copy, locale } = useSession()
  const text = copy.clinicPage
  const [stackedRow, stackedText] = useStackedRow()
  const query = useGraphQL<ClinicDetailQuery, ClinicDetailQueryVariables>(keys.clinic(id), CLINIC_DETAIL, { id })
  const clinic: Clinic | null = query.data?.clinicDetail ?? null

  if (!clinic) {
    if (query.isFetching) return <ActivityIndicator color={colors.pine} style={styles.spinner} />
    return <Text style={[styles.soft, styles.missing]}>{query.isError ? copy.errors.network : copy.errors.generic}</Text>
  }

  const whatsapp = whatsappUrl(clinic.whatsapp, copy.whatsappMessage.clinic(clinic.name))
  const hours = weekHours(clinic.openingHours, text)
  const day = (iso: string) => capitalizeFirst(formatDay(iso, locale, { weekday: true, month: 'short' }))

  return (
    <ScrollView contentContainerStyle={styles.screen}>
      <Stack.Screen options={{ title: clinic.name }} />

      {clinic.photoUrls.length ? (
        <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.photos}>
          {clinic.photoUrls.map((url) => (
            <Image key={url} source={{ uri: url }} style={[styles.photo, clinic.photoUrls.length === 1 && styles.photoOnly]} accessible={false} />
          ))}
        </ScrollView>
      ) : null}

      <View style={[styles.who, stackedRow]}>
        {clinic.logoUrl ? (
          <Image source={{ uri: clinic.logoUrl }} style={styles.logo} resizeMode="contain" accessible={false} />
        ) : (
          <View style={[styles.logo, styles.logoEmpty]}>
            <Text style={styles.logoLetter}>{clinic.name.replace(/[^\p{L}\p{N}]/gu, '').charAt(0).toUpperCase()}</Text>
          </View>
        )}
        <View style={[styles.whoText, stackedText]}>
          <Text style={styles.eyebrow}>{text.eyebrow}</Text>
          <Text style={styles.name}>{clinic.name}</Text>
        </View>
      </View>
      <Text style={styles.soft}>{[clinic.city, clinic.district, clinic.address].filter(Boolean).join(', ')}</Text>
      {clinic.licenseNumber ? <Text style={styles.faint}>{text.license(clinic.licenseNumber)}</Text> : null}
      <View style={styles.row}>
        {clinic.ratingAverage && clinic.reviewsCount ? (
          <Text style={styles.rating}>
            ★ {formatRating(clinic.ratingAverage)} <Text style={styles.faint}>· {copy.search.reviews(clinic.reviewsCount)}</Text>
          </Text>
        ) : null}
        <Pressable onPress={() => Linking.openURL(clinicMapUrl(clinic))} accessibilityRole="link" hitSlop={6}>
          <Text style={styles.mapLink}>{text.openIn2gis}</Text>
        </Pressable>
      </View>

      <View style={styles.actions}>
        {whatsapp ? (
          <Pressable
            style={[styles.button, styles.buttonPrimary]}
            onPress={() => {
              track('whatsapp_opened')
              void Linking.openURL(whatsapp)
            }}
            accessibilityRole="link"
            testID="clinic-whatsapp"
          >
            <Text style={styles.buttonPrimaryText}>{text.whatsapp}</Text>
          </Pressable>
        ) : null}
        <Pressable style={styles.button} onPress={() => Linking.openURL(`tel:${clinic.phone}`)} accessibilityRole="link">
          <Text style={styles.buttonText}>{text.call}</Text>
        </Pressable>
      </View>

      {clinic.description ? (
        <>
          <Text style={styles.heading}>{text.about}</Text>
          <Text style={styles.body}>{clinic.description}</Text>
        </>
      ) : null}

      <Text style={styles.heading}>{text.dentists}</Text>
      {clinic.dentists.length ? (
        clinic.dentists.map((dentist) => {
          const next = dentist.slots[0]
          const facts = [dentist.specializations.join(', '), dentist.yearsOfExperience ? copy.search.experience(dentist.yearsOfExperience) : null]
            .filter(Boolean)
            .join(' · ')
          return (
            <View key={dentist.id} style={styles.card}>
              <Pressable
                style={[styles.who, stackedRow]}
                onPress={() => router.push({ pathname: '/dentist/[id]', params: { id: dentist.id } })}
                accessibilityRole="link"
                testID="clinic-dentist"
              >
                <Portrait url={dentist.photoUrl} name={dentist.fullName} size={56} />
                <View style={[styles.whoText, stackedText]}>
                  <Text style={styles.cardTitle}>{dentist.fullName} ›</Text>
                  {facts ? <Text style={styles.faint}>{facts}</Text> : null}
                  {dentist.ratingAverage && dentist.reviewsCount ? (
                    <Text style={styles.ratingSmall}>
                      ★ {formatRating(dentist.ratingAverage)} <Text style={styles.faint}>· {copy.search.reviews(dentist.reviewsCount)}</Text>
                    </Text>
                  ) : null}
                </View>
              </Pressable>
              {dentist.consultationPrice ? (
                <Text style={styles.body}>
                  {copy.dentistPage.visit}: {formatMoney(dentist.consultationPrice)}
                </Text>
              ) : null}
              {!dentist.hasSchedule ? (
                <Text style={styles.faint}>{text.noSchedule}</Text>
              ) : next ? (
                <View style={styles.slotDay}>
                  <Text style={styles.slotDate}>{day(next.date)}</Text>
                  <View style={styles.slots}>
                    {next.times.slice(0, TIMES_SHOWN).map((iso) => (
                      <Pressable
                        key={iso}
                        onPress={() => {
                          track('slot_opened')
                          router.push({
                            pathname: '/book',
                            params: { dentistId: dentist.id, clinicId: clinic.id, at: iso, dentistName: dentist.fullName, clinicName: clinic.name },
                          })
                        }}
                        accessibilityRole="button"
                        accessibilityLabel={`${copy.dentistPage.book} ${day(next.date)} ${formatTime(iso)}`}
                        testID="slot"
                      >
                        <Text style={styles.slot}>{formatTime(iso)}</Text>
                      </Pressable>
                    ))}
                  </View>
                </View>
              ) : (
                <Text style={styles.faint}>{text.noSlots}</Text>
              )}
            </View>
          )
        })
      ) : (
        <Text style={styles.soft}>{text.noDentists}</Text>
      )}

      <Text style={styles.heading}>{text.hours}</Text>
      {hours.length && clinic.openingHours.length ? (
        <View style={styles.hours}>
          {hours.map(([days, value]) => (
            <View key={days} style={styles.hoursRow}>
              <Text style={styles.hoursDays}>{days}</Text>
              <Text style={styles.body}>{value}</Text>
            </View>
          ))}
        </View>
      ) : (
        <Text style={styles.faint}>{text.noHours}</Text>
      )}

      {clinic.branchNames.length ? (
        <>
          <Text style={styles.heading}>{text.branches}</Text>
          <View style={styles.tags}>
            {clinic.branchNames.map((branch) => (
              <Text key={branch} style={styles.chip}>
                {branch}
              </Text>
            ))}
          </View>
        </>
      ) : null}

      {clinic.services.length ? (
        <>
          <Text style={styles.heading}>{text.services}</Text>
          {clinic.services.map((item) => (
            <View key={item.id} style={styles.service}>
              <Text style={styles.serviceName}>
                {[item.service.name, item.serviceVariant?.name].filter(Boolean).join(' · ')}
              </Text>
              <Text style={styles.price}>{priceLine(item.priceFrom, item.priceTo, { priceOnRequest: text.priceOnRequest, upTo: copy.cabinet.clinic.upTo })}</Text>
              {item.notes ? <Text style={styles.faint}>{item.notes}</Text> : null}
            </View>
          ))}
        </>
      ) : null}

      <Text style={styles.heading}>{text.reviews}</Text>
      {clinic.tagCounts.length ? (
        <View style={styles.tags}>
          {clinic.tagCounts.map(({ tag, count }) => (
            <Text key={tag} style={styles.chip}>
              {copy.profile.tags[tag] ?? tag} <Text style={styles.faint}>{count}</Text>
            </Text>
          ))}
        </View>
      ) : null}
      {clinic.reviews.length ? (
        clinic.reviews.map((review) => (
          <View key={review.id} style={styles.card}>
            <Text style={styles.rating}>
              {'★'.repeat(review.rating)}
              <Text style={styles.faint}>
                {'  '}
                {review.authorName}
              </Text>
            </Text>
            {review.tags.length ? <Text style={styles.faint}>{review.tags.map((tag) => copy.profile.tags[tag] ?? tag).join(' · ')}</Text> : null}
            {review.body ? <Text style={styles.body}>{review.body}</Text> : null}
            <Pressable
              onPress={() => router.push({ pathname: '/report-review', params: { reviewId: review.id, author: review.authorName } })}
              accessibilityRole="button"
              hitSlop={8}
              style={styles.report}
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

const styles = StyleSheet.create({
  spinner: { marginTop: space(16) },
  missing: { marginTop: space(16), textAlign: 'center' },
  screen: { padding: space(5), gap: space(2.5), paddingBottom: space(12) },
  photos: { gap: space(2) },
  photo: { width: 300, height: 150, borderRadius: radius.lg, backgroundColor: colors.sand },
  photoOnly: { width: 350, height: 175 },
  who: { flexDirection: 'row', gap: space(3), alignItems: 'center' },
  whoText: { flex: 1, gap: space(0.5) },
  logo: { width: 64, height: 64, borderRadius: radius.lg, borderWidth: 1, borderColor: colors.line, backgroundColor: colors.surface },
  logoEmpty: { alignItems: 'center', justifyContent: 'center', borderWidth: 0, backgroundColor: colors.sand },
  logoLetter: { fontSize: 26, fontWeight: '500', color: colors.pine },
  eyebrow: { fontSize: 13, fontWeight: '600', color: colors.pine },
  name: { fontSize: 26, fontWeight: '600', color: colors.ink },
  soft: { fontSize: 15, color: colors.inkSoft },
  faint: { fontSize: 13, color: colors.inkFaint },
  row: { flexDirection: 'row', flexWrap: 'wrap', gap: space(4), alignItems: 'center' },
  rating: { fontSize: 15, color: colors.warn, fontWeight: '600' },
  ratingSmall: { fontSize: 13, color: colors.warn, fontWeight: '600' },
  mapLink: { fontSize: 14, color: colors.inkFaint, textDecorationLine: 'underline' },
  actions: { flexDirection: 'row', flexWrap: 'wrap', gap: space(2), marginTop: space(2) },
  button: { flexGrow: 1, minHeight: 46, paddingVertical: space(2), paddingHorizontal: space(4), alignItems: 'center', justifyContent: 'center', borderWidth: 1, borderColor: colors.lineStrong, borderRadius: radius.md, backgroundColor: colors.surface },
  buttonText: { fontSize: 15, fontWeight: '600', color: colors.ink },
  buttonPrimary: { borderColor: colors.pine, backgroundColor: colors.pine },
  buttonPrimaryText: { fontSize: 15, fontWeight: '600', color: colors.onPine },
  heading: { marginTop: space(5), fontSize: 20, fontWeight: '600', color: colors.ink },
  body: { fontSize: 15, color: colors.ink, lineHeight: 22 },
  card: { padding: space(4), gap: space(2), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, backgroundColor: colors.surface },
  cardTitle: { fontSize: 16, fontWeight: '600', color: colors.ink },
  slotDay: { gap: space(1) },
  slotDate: { fontSize: 12, color: colors.inkFaint },
  slots: { flexDirection: 'row', flexWrap: 'wrap', gap: space(1.5) },
  slot: { overflow: 'hidden', paddingHorizontal: space(2.5), paddingVertical: space(1), borderWidth: 1, borderColor: colors.pine, borderRadius: radius.sm, fontSize: 14, color: colors.pineStrong },
  hours: { gap: space(1) },
  hoursRow: { flexDirection: 'row', gap: space(3) },
  hoursDays: { width: 104, fontSize: 15, fontWeight: '500', color: colors.inkSoft },
  service: { padding: space(3), gap: space(1), borderRadius: radius.md, backgroundColor: colors.sand },
  serviceName: { fontSize: 15, fontWeight: '500', color: colors.ink },
  price: { fontSize: 14, color: colors.pineStrong },
  tags: { flexDirection: 'row', flexWrap: 'wrap', gap: space(2) },
  chip: { paddingHorizontal: space(3), paddingVertical: space(1.5), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, fontSize: 14, color: colors.ink },
  report: { alignSelf: 'flex-end' },
  reportText: { fontSize: 12, color: colors.inkFaint },
})
