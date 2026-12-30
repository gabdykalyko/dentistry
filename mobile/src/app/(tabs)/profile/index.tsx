import { Link } from 'expo-router'
import { useCallback } from 'react'
import { Linking, Pressable, RefreshControl, ScrollView, StyleSheet, Text, View } from 'react-native'

import { API_URL } from '@/api/client'
import { keys, useGraphQL, useRefetchOnFocus } from '@/api/query'
import { MY_DENTIST_OVERVIEW } from '@/api/documents'
import type { MyDentistOverviewQuery } from '@/api/generated/types'
import { ask, notify } from '@/lib/dialog'
import { formatDay, formatRating } from '@/lib/format'
import { useSession } from '@/lib/session'
import { openSitePage } from '@/lib/site'
import { colors, radius, space } from '@/lib/theme'

type Overview = NonNullable<MyDentistOverviewQuery['myDentistOverview']>

// How patients see this dentist, and where their cases stand in moderation.
export default function ProfileScreen() {
  const { signedIn, copy, locale, signOut, user, isProfessional, deleteAccount } = useSession()

  // Both stores require deletion to start in the app. A patient's account
  // goes at once; a professional's becomes a request for staff.
  const confirmDeletion = async () => {
    const sure = await ask(
      copy.deleteAccount.confirmTitle,
      isProfessional ? copy.deleteAccount.confirmProfessional : copy.deleteAccount.confirmPatient,
      { keep: copy.deleteAccount.keep, confirm: copy.deleteAccount.confirm },
    )
    if (!sure) return
    const outcome = await deleteAccount()
    if (outcome === 'requested') notify(copy.deleteAccount.requested)
    else if (outcome !== 'deleted') notify(copy.deleteAccount.failed)
  }
  const overviewQuery = useGraphQL<MyDentistOverviewQuery>(keys.myOverview, MY_DENTIST_OVERVIEW, undefined, {
    enabled: signedIn && isProfessional,
  })
  const overview: Overview | null = overviewQuery.data?.myDentistOverview ?? null
  const loading = overviewQuery.isFetching
  const { refetch } = overviewQuery
  const load = useCallback(() => void refetch(), [refetch])
  const text = copy.profile

  // Again on every visit: a case may have been approved since.
  useRefetchOnFocus(load)

  if (!signedIn) {
    return (
      <ScrollView contentInsetAdjustmentBehavior="automatic" contentContainerStyle={styles.center}>
        <Text style={styles.centerText}>{copy.patientHint}</Text>
        <Link href={{ pathname: '/login', params: { next: '/profile' } }} asChild>
          <Pressable style={styles.primary} accessibilityRole="button" testID="sign-in">
            <Text style={styles.primaryText}>{copy.signInPrompt}</Text>
          </Pressable>
        </Link>
      </ScrollView>
    )
  }

  // A patient: who they are, and the way out. Their visits are on their tab.
  if (!isProfessional) {
    return (
      <ScrollView contentInsetAdjustmentBehavior="automatic" contentContainerStyle={styles.screen}>
        <Text style={styles.name}>{[user?.firstName, user?.lastName].filter(Boolean).join(' ')}</Text>
        <Text style={styles.muted}>{copy.patientSignedIn}</Text>
        <CabinetLinks />

      <Pressable onPress={() => openSitePage('/account', locale)} style={styles.delete} accessibilityRole="link">
        <Text style={styles.deleteText}>{copy.cabinet.nameOnSite}</Text>
      </Pressable>
        <Pressable onPress={signOut} style={styles.signOut} accessibilityRole="button" testID="sign-out">
          <Text style={styles.signOutText}>{copy.signOut}</Text>
        </Pressable>
        <Pressable onPress={confirmDeletion} style={styles.delete} accessibilityRole="button">
          <Text style={styles.deleteText}>{copy.deleteAccount.button}</Text>
        </Pressable>
        <PrivacyLink />
        <ForProfessionalsLink />
      </ScrollView>
    )
  }

  const date = (iso: string) => formatDay(iso, locale, { month: 'short' })

  return (
    <ScrollView
      contentInsetAdjustmentBehavior="automatic"
      contentContainerStyle={styles.screen}
      refreshControl={<RefreshControl refreshing={loading} onRefresh={load} tintColor={colors.pine} />}
    >
      {/* A clinic's admin who is no doctor has no overview: still a name. */}
      {!user?.dentistProfile ? (
        <Text style={styles.name}>{[user?.firstName, user?.lastName].filter(Boolean).join(' ')}</Text>
      ) : null}
      {overview ? (
        <>
          <Text style={styles.name}>{overview.fullName}</Text>
          <Text style={[styles.badge, overview.documentsVerified ? styles.verified : styles.unverified]}>
            {overview.documentsVerified ? `✓ ${text.verified}` : text.notVerified}
          </Text>

          <View style={styles.stats}>
            <Stat label={text.rating} value={overview.ratingAverage ? formatRating(overview.ratingAverage) : '—'} />
            <Stat label={text.reviews} value={String(overview.reviewsCount)} />
            <Stat label={text.cases} value={String(overview.cases.filter((item) => item.status === 'approved').length)} />
          </View>

          {overview.tagCounts.length ? (
            <>
              <Text style={styles.heading}>{text.patientsNote}</Text>
              <View style={styles.tags}>
                {overview.tagCounts.map(({ tag, count }) => (
                  <Text key={tag} style={styles.tag}>
                    {text.tags[tag] ?? tag} <Text style={styles.muted}>{count}</Text>
                  </Text>
                ))}
              </View>
            </>
          ) : null}

          <Text style={styles.heading}>{text.reviews}</Text>
          {overview.recentReviews.length ? (
            overview.recentReviews.map((review) => (
              <View key={review.id} style={styles.card}>
                <Text style={styles.stars}>
                  {'★'.repeat(review.rating)}
                  <Text style={styles.muted}>
                    {'  '}
                    {review.authorName} · {date(review.createdAt)}
                  </Text>
                </Text>
                {review.tags.length ? (
                  <Text style={styles.muted}>{review.tags.map((tag) => text.tags[tag] ?? tag).join(' · ')}</Text>
                ) : null}
                {review.body ? <Text style={styles.body}>{review.body}</Text> : null}
              </View>
            ))
          ) : (
            <Text style={styles.muted}>{text.noReviews}</Text>
          )}

          <Text style={styles.heading}>{text.cases}</Text>
          {overview.cases.length ? (
            overview.cases.map((item) => (
              <View key={item.id} style={styles.caseRow}>
                <View style={styles.caseText}>
                  <Text style={styles.body}>{item.title}</Text>
                  <Text style={styles.muted}>
                    {[item.procedureName, `${item.photosCount} ${text.photos}`, date(item.createdAt)].filter(Boolean).join(' · ')}
                  </Text>
                </View>
                <Text style={[styles.status, item.status === 'approved' ? styles.verified : item.status === 'rejected' ? styles.rejected : styles.pending]}>
                  {text.caseStatus[item.status] ?? item.status}
                </Text>
              </View>
            ))
          ) : (
            <Text style={styles.muted}>{text.noCases}</Text>
          )}
        </>
      ) : null}

      <CabinetLinks />

      <Pressable onPress={signOut} style={styles.signOut} accessibilityRole="button" testID="sign-out">
        <Text style={styles.signOutText}>{copy.signOut}</Text>
      </Pressable>
      <Pressable onPress={confirmDeletion} style={styles.delete} accessibilityRole="button">
        <Text style={styles.deleteText}>{copy.deleteAccount.button}</Text>
      </Pressable>
      <PrivacyLink />
      <ForProfessionalsLink />
    </ScrollView>
  )
}

// Each role its own way in, as in the site's menu: a doctor their profile, a
// clinic's admin their clinics, someone who is both, both. A patient sees
// neither; becoming a doctor or registering a clinic is the small
// «Врачам и клиникам» link at the bottom (the site's footer link).
function CabinetLinks() {
  const { copy, user } = useSession()
  const text = copy.cabinet
  const hasProfile = Boolean(user?.dentistProfile)
  const hasClinics = Boolean(user?.managedClinics.length)
  if (!hasProfile && !hasClinics) return null
  return (
    <>
      <Text style={styles.heading}>{text.title}</Text>
      <View style={styles.links}>
        {hasProfile ? (
          <Link href="/doctor" asChild>
            <Pressable style={hasClinics ? styles.linkRow : styles.linkRowLast} accessibilityRole="button" testID="cabinet-doctor">
              <Text style={styles.linkText}>{text.doctorProfile}</Text>
              <Text style={styles.linkArrow}>›</Text>
            </Pressable>
          </Link>
        ) : null}
        {hasClinics ? (
          <Link href="/clinics" asChild>
            <Pressable style={styles.linkRowLast} accessibilityRole="button" testID="cabinet-clinics">
              <Text style={styles.linkText}>{text.myClinics}</Text>
              <Text style={styles.linkArrow}>›</Text>
            </Pressable>
          </Link>
        ) : null}
      </View>
    </>
  )
}

// The quiet way in for a doctor or a clinic, under everything else.
function ForProfessionalsLink() {
  const { copy } = useSession()
  return (
    <Link href="/for-professionals" asChild>
      <Pressable style={styles.delete} accessibilityRole="link" testID="for-professionals">
        <Text style={styles.deleteText}>{copy.cabinet.forProfessionals}</Text>
      </Pressable>
    </Link>
  )
}

// The site's policy and terms, in the app's language.
export function PrivacyLink() {
  const { copy, locale } = useSession()
  const open = (page: string) => Linking.openURL(`${API_URL}${locale === 'kk' ? '/kk' : ''}/${page}`)
  return (
    <>
      <Pressable accessibilityRole="link" onPress={() => open('privacy')} style={styles.delete}>
        <Text style={styles.deleteText}>{copy.privacy}</Text>
      </Pressable>
      <Pressable accessibilityRole="link" onPress={() => open('terms')} style={styles.delete}>
        <Text style={styles.deleteText}>{copy.terms}</Text>
      </Pressable>
    </>
  )
}

function Stat({ label, value }: { label: string; value: string }) {
  return (
    <View style={styles.stat}>
      <Text style={styles.statValue}>{value}</Text>
      <Text style={styles.muted}>{label}</Text>
    </View>
  )
}

const styles = StyleSheet.create({
  screen: { padding: space(5), gap: space(3), paddingBottom: space(12) },
  name: { fontSize: 26, fontWeight: '600', color: colors.ink },
  badge: { alignSelf: 'flex-start', overflow: 'hidden', paddingHorizontal: space(3), paddingVertical: space(1.5), borderRadius: radius.lg, fontSize: 13 },
  verified: { backgroundColor: colors.pineTint, color: colors.pineStrong },
  unverified: { backgroundColor: colors.sand, color: colors.inkSoft },
  rejected: { backgroundColor: colors.dangerTint, color: colors.danger },
  pending: { backgroundColor: colors.warnTint, color: colors.warn },
  stats: { flexDirection: 'row', gap: space(3), marginTop: space(2) },
  stat: { flex: 1, padding: space(3), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, backgroundColor: colors.surface, gap: space(1) },
  statValue: { fontSize: 22, fontWeight: '600', color: colors.ink },
  heading: { marginTop: space(4), fontSize: 18, fontWeight: '600', color: colors.ink },
  tags: { flexDirection: 'row', flexWrap: 'wrap', gap: space(2) },
  tag: { paddingHorizontal: space(3), paddingVertical: space(1.5), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, fontSize: 14, color: colors.ink },
  card: { padding: space(4), gap: space(1.5), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, backgroundColor: colors.surface },
  stars: { color: colors.warn, fontSize: 15 },
  body: { fontSize: 15, color: colors.ink, lineHeight: 21 },
  muted: { fontSize: 13, color: colors.inkFaint },
  caseRow: { flexDirection: 'row', alignItems: 'center', gap: space(3), paddingVertical: space(3), borderBottomWidth: 1, borderBottomColor: colors.line },
  caseText: { flex: 1, gap: space(1) },
  center: { flexGrow: 1, alignItems: 'center', justifyContent: 'center', padding: space(8), gap: space(4) },
  centerText: { fontSize: 15, color: colors.inkSoft, textAlign: 'center' },
  primary: { minHeight: 48, paddingVertical: space(2), paddingHorizontal: space(8), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  primaryText: { color: colors.onPine, fontSize: 16, fontWeight: '600' },
  signOut: { marginTop: space(8), minHeight: 48, paddingVertical: space(2), alignItems: 'center', justifyContent: 'center', borderWidth: 1, borderColor: colors.lineStrong, borderRadius: radius.md },
  signOutText: { fontSize: 16, color: colors.danger },
  delete: { marginTop: space(3), alignItems: 'center', paddingVertical: space(3) },
  deleteText: { fontSize: 14, color: colors.inkFaint, textDecorationLine: 'underline' },
  links: { borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, backgroundColor: colors.surface },
  linkRow: { flexDirection: 'row', alignItems: 'center', paddingHorizontal: space(4), minHeight: 52, borderBottomWidth: 1, borderBottomColor: colors.line },
  linkRowLast: { flexDirection: 'row', alignItems: 'center', paddingHorizontal: space(4), minHeight: 52 },
  linkText: { flex: 1, fontSize: 16, color: colors.ink },
  linkArrow: { fontSize: 20, color: colors.inkFaint },
  status: { overflow: 'hidden', paddingHorizontal: space(2.5), paddingVertical: space(1), borderRadius: radius.lg, fontSize: 12 },
})
