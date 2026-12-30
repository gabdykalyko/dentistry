import { Link, router } from 'expo-router'
import { FlatList, Linking, Pressable, RefreshControl, StyleSheet, Text, View } from 'react-native'

import { LoadFailed } from '@/components/LoadFailed'
import { useRefetchOnFocus } from '@/api/query'
import { useMyVisits, useUpdateStatus, type Visit } from '@/lib/requests'
import { StatusBadge } from '@/components/StatusBadge'
import { ask, notify } from '@/lib/dialog'
import { formatWhen } from '@/lib/format'
import { clinicMapUrl } from '@/lib/maps'
import { track } from '@/lib/track'
import { whatsappUrl } from '@/lib/whatsapp'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

// The patient's own requests and visits, soonest first.
export default function VisitsScreen() {
  const { signedIn, copy, locale } = useSession()
  const { visits, loading, failed, reload } = useMyVisits()
  const { change } = useUpdateStatus(copy.updateFailed)
  useRefetchOnFocus(reload)

  // The patient may call off a visit and nothing else (UpdateStatusMutation).
  const cancel = async (visit: Visit) => {
    if (!(await ask(copy.visits.cancelConfirm, undefined, { keep: copy.visits.keep, confirm: copy.visits.cancel }))) return
    const failed = await change(visit.id, 'cancelled')
    if (failed) notify(failed)
  }

  // The dentist's own WhatsApp, else the clinic's, as on the site's /visits
  // (WhatsappHelper#booking_whatsapp_url).
  const whatsappFor = (visit: Visit) =>
    whatsappUrl(
      visit.dentistProfile.whatsapp ?? visit.clinic.whatsapp,
      copy.whatsappMessage.dentistAt(visit.dentistProfile.fullName, visit.clinic.name),
    )

  if (!signedIn) {
    return (
      <View style={styles.center}>
        <Text style={styles.soft}>{copy.visits.signIn}</Text>
        <Link href="/login" asChild>
          <Pressable style={styles.primary} accessibilityRole="button">
            <Text style={styles.primaryText}>{copy.signInPrompt}</Text>
          </Pressable>
        </Link>
      </View>
    )
  }

  return (
    <FlatList
      contentInsetAdjustmentBehavior="automatic"
      data={visits}
      keyExtractor={(visit) => visit.id}
      contentContainerStyle={styles.list}
      refreshControl={<RefreshControl refreshing={loading} onRefresh={reload} tintColor={colors.pine} />}
      ListEmptyComponent={
        loading ? undefined : failed ? <LoadFailed onRetry={reload} /> : <Text style={[styles.soft, styles.empty]}>{copy.visits.empty}</Text>
      }
      renderItem={({ item }) => (
        <View style={styles.card}>
          <View style={styles.row}>
            <Text style={styles.when}>{formatWhen(item.requestedAt, locale)}</Text>
            <StatusBadge status={item.status} />
          </View>
          <Text style={styles.name}>{item.dentistProfile.fullName}</Text>
          <Text style={styles.faint}>
            {item.clinic.name}, {item.clinic.address}
          </Text>
          {item.reviewable ? (
            <Pressable
              style={styles.action}
              onPress={() =>
                router.push({
                  pathname: '/review',
                  params: { appointmentId: item.id, dentistName: item.dentistProfile.fullName, clinicName: item.clinic.name },
                })
              }
              accessibilityRole="button"
            >
              <Text style={styles.actionText}>{copy.visits.review}</Text>
            </Pressable>
          ) : null}
          {item.cancellable ? (
            <View style={styles.contacts}>
              {whatsappFor(item) ? (
                <Pressable
                  style={styles.chip}
                  onPress={() => {
                    track('whatsapp_opened')
                    void Linking.openURL(whatsappFor(item) as string)
                  }}
                  accessibilityRole="link"
                  testID="visit-whatsapp"
                >
                  <Text style={styles.chipText}>{copy.visits.whatsapp}</Text>
                </Pressable>
              ) : null}
              <Pressable style={styles.chip} onPress={() => Linking.openURL(clinicMapUrl(item.clinic))} accessibilityRole="link" testID="visit-route">
                <Text style={styles.chipText}>{copy.visits.route}</Text>
              </Pressable>
            </View>
          ) : null}
          {item.cancellable ? (
            <Pressable style={styles.action} onPress={() => cancel(item)} accessibilityRole="button">
              <Text style={styles.cancelText}>{copy.visits.cancel}</Text>
            </Pressable>
          ) : null}
        </View>
      )}
    />
  )
}

const styles = StyleSheet.create({
  list: { padding: space(4), gap: space(3) },
  center: { flex: 1, alignItems: 'center', justifyContent: 'center', padding: space(8), gap: space(4) },
  card: { padding: space(4), gap: space(1.5), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, backgroundColor: colors.surface },
  row: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', gap: space(2) },
  when: { flexShrink: 1, fontSize: 15, fontWeight: '600', color: colors.ink },
  name: { fontSize: 16, color: colors.ink },
  soft: { fontSize: 15, color: colors.inkSoft, textAlign: 'center' },
  faint: { fontSize: 14, color: colors.inkFaint },
  empty: { marginTop: space(10) },
  action: { marginTop: space(2), paddingVertical: space(2) },
  contacts: { flexDirection: 'row', flexWrap: 'wrap', gap: space(2), marginTop: space(2) },
  chip: { paddingHorizontal: space(3.5), paddingVertical: space(2), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg },
  chipText: { fontSize: 14, fontWeight: '500', color: colors.inkSoft },
  actionText: { fontSize: 15, color: colors.pine, fontWeight: '500' },
  cancelText: { fontSize: 15, color: colors.danger },
  primary: { minHeight: 48, paddingVertical: space(2), paddingHorizontal: space(8), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  primaryText: { color: colors.onPine, fontSize: 16, fontWeight: '600' },
})
