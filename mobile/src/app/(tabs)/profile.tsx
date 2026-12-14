import { Link, useFocusEffect } from 'expo-router'
import { useCallback, useState } from 'react'
import { Alert, Linking, Pressable, RefreshControl, ScrollView, StyleSheet, Text, View } from 'react-native'

import { API_URL } from '@/api/client'

import { graphql } from '@/api/client'
import { MY_DENTIST_OVERVIEW } from '@/api/documents'
import type { MyDentistOverviewQuery } from '@/api/generated/types'
import { formatDay } from '@/lib/format'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

type Overview = NonNullable<MyDentistOverviewQuery['myDentistOverview']>

// How patients see this dentist, and where their cases stand in moderation.
export default function ProfileScreen() {
  const { token, copy, locale, signOut, user, isProfessional, deleteAccount } = useSession()

  // Both stores require deletion to start in the app. A patient's account
  // goes at once; a professional's becomes a request for staff.
  const confirmDeletion = () =>
    Alert.alert(
      copy.deleteAccount.confirmTitle,
      isProfessional ? copy.deleteAccount.confirmProfessional : copy.deleteAccount.confirmPatient,
      [
        { text: copy.deleteAccount.keep, style: 'cancel' },
        {
          text: copy.deleteAccount.confirm,
          style: 'destructive',
          onPress: async () => {
            const outcome = await deleteAccount()
            if (outcome === 'requested') Alert.alert(copy.deleteAccount.requested)
            else if (outcome !== 'deleted') Alert.alert(copy.deleteAccount.failed)
          },
        },
      ],
    )
  const [overview, setOverview] = useState<Overview | null>(null)
  const [loading, setLoading] = useState(true)
  const text = copy.profile

  const load = useCallback(async () => {
    if (!token || !isProfessional) return
    setLoading(true)
    const data = await graphql<MyDentistOverviewQuery>(MY_DENTIST_OVERVIEW, undefined, token).catch(() => null)
    setOverview(data?.myDentistOverview ?? null)
    setLoading(false)
  }, [token, isProfessional])

  // Again on every visit: a case may have been approved since.
  useFocusEffect(
    useCallback(() => {
      load()
    }, [load]),
  )

  if (!token) {
    return (
      <View style={styles.center}>
        <Text style={styles.centerText}>{copy.patientHint}</Text>
        <Link href="/login" asChild>
          <Pressable style={styles.primary} accessibilityRole="button" testID="sign-in">
            <Text style={styles.primaryText}>{copy.signInPrompt}</Text>
          </Pressable>
        </Link>
      </View>
    )
  }

  // A patient: who they are, and the way out. Their visits are on their tab.
  if (!isProfessional) {
    return (
      <View style={styles.screen}>
        <Text style={styles.name}>{[user?.firstName, user?.lastName].filter(Boolean).join(' ')}</Text>
        <Text style={styles.muted}>{copy.patientHint}</Text>
        <Pressable onPress={signOut} style={styles.signOut} accessibilityRole="button" testID="sign-out">
          <Text style={styles.signOutText}>{copy.signOut}</Text>
        </Pressable>
        <Pressable onPress={confirmDeletion} style={styles.delete} accessibilityRole="button">
          <Text style={styles.deleteText}>{copy.deleteAccount.button}</Text>
        </Pressable>
        <PrivacyLink />
      </View>
    )
  }

  const date = (iso: string) => formatDay(iso, locale, { month: 'short' })

  return (
    <ScrollView
      contentContainerStyle={styles.screen}
      refreshControl={<RefreshControl refreshing={loading} onRefresh={load} tintColor={colors.pine} />}
    >
      {overview ? (
        <>
          <Text style={styles.name}>{overview.fullName}</Text>
          <Text style={[styles.badge, overview.documentsVerified ? styles.verified : styles.unverified]}>
            {overview.documentsVerified ? `✓ ${text.verified}` : text.notVerified}
          </Text>

          <View style={styles.stats}>
            <Stat label={text.rating} value={overview.ratingAverage ? overview.ratingAverage.toFixed(1) : '—'} />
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

      <Pressable onPress={signOut} style={styles.signOut} accessibilityRole="button" testID="sign-out">
        <Text style={styles.signOutText}>{copy.signOut}</Text>
      </Pressable>
      <Pressable onPress={confirmDeletion} style={styles.delete} accessibilityRole="button">
        <Text style={styles.deleteText}>{copy.deleteAccount.button}</Text>
      </Pressable>
      <PrivacyLink />
    </ScrollView>
  )
}

// The site's policy and terms, in the app's language.
export function PrivacyLink() {
  const { copy, locale } = useSession()
  const open = (page: string) => Linking.openURL(`${API_URL}${locale === 'kk' ? '/kk' : ''}/${page}`)
  return (
    <>
      <Pressable onPress={() => open('privacy')} style={styles.delete}>
        <Text style={styles.deleteText}>{copy.privacy}</Text>
      </Pressable>
      <Pressable onPress={() => open('terms')} style={styles.delete}>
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
  center: { flex: 1, alignItems: 'center', justifyContent: 'center', padding: space(8), gap: space(4) },
  centerText: { fontSize: 15, color: colors.inkSoft, textAlign: 'center' },
  primary: { height: 48, paddingHorizontal: space(8), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  primaryText: { color: colors.onPine, fontSize: 16, fontWeight: '600' },
  signOut: { marginTop: space(8), height: 48, alignItems: 'center', justifyContent: 'center', borderWidth: 1, borderColor: colors.lineStrong, borderRadius: radius.md },
  signOutText: { fontSize: 16, color: colors.danger },
  delete: { marginTop: space(3), alignItems: 'center', paddingVertical: space(3) },
  deleteText: { fontSize: 14, color: colors.inkFaint, textDecorationLine: 'underline' },
  status: { overflow: 'hidden', paddingHorizontal: space(2.5), paddingVertical: space(1), borderRadius: radius.lg, fontSize: 12 },
})
