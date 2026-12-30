import { Stack, useLocalSearchParams } from 'expo-router'
import { useState } from 'react'
import { Linking, Pressable, ScrollView, StyleSheet, Text, View } from 'react-native'

import { ask } from '@/lib/dialog'
import { StatusBadge } from '@/components/StatusBadge'
import { NEXT_STATUSES } from '@/lib/copy'
import { formatWhen } from '@/lib/format'
import { useIncomingRequests, useUpdateStatus } from '@/lib/requests'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

export default function RequestScreen() {
  const { id } = useLocalSearchParams<{ id: string }>()
  const { copy, locale } = useSession()
  const { requests } = useIncomingRequests()
  const { change: update } = useUpdateStatus(copy.updateFailed)
  const [busy, setBusy] = useState<string | null>(null)
  const [error, setError] = useState<string | null>(null)
  const request = requests.find((candidate) => candidate.id === id)

  if (!request) return <Stack.Screen options={{ title: '' }} />

  const change = async (status: string) => {
    // There is no way back from «отменена», and the patient is told at once.
    if (status === 'cancelled' && !(await ask(copy.cancelRequest.title, copy.cancelRequest.body, copy.cancelRequest))) return
    setBusy(status)
    setError(await update(request.id, status))
    setBusy(null)
  }

  return (
    <ScrollView contentContainerStyle={styles.screen}>
      <Stack.Screen options={{ title: request.patientName ?? copy.patient }} />
      <StatusBadge status={request.status} />

      <Row label={copy.when} value={formatWhen(request.requestedAt, locale)} />
      <Row label={copy.dentist} value={request.dentistProfile.fullName} />
      <Row label={copy.clinic} value={request.clinic.name} />
      {request.comment ? <Row label={copy.comment} value={request.comment} /> : null}

      {request.patientPhone ? (
        <Pressable
          style={styles.secondary}
          onPress={() => Linking.openURL(`tel:${request.patientPhone}`)}
          accessibilityRole="button"
        >
          <Text style={styles.secondaryText}>
            {copy.call} {request.patientPhone}
          </Text>
        </Pressable>
      ) : null}

      {request.patientTelegramUrl ? (
        <Pressable
          style={styles.secondary}
          onPress={() => Linking.openURL(request.patientTelegramUrl!)}
          accessibilityRole="button"
        >
          <Text style={styles.secondaryText}>{copy.writeInTelegram}</Text>
        </Pressable>
      ) : null}

      {error ? (
        <Text style={styles.error} accessibilityRole="alert">
          {error}
        </Text>
      ) : null}

      <View style={styles.actions}>
        {(NEXT_STATUSES[request.status] ?? [])
          // «Приём состоялся» only once its time has come (the server refuses it earlier).
          .filter((status) => status !== 'completed' || new Date(request.requestedAt).getTime() <= Date.now())
          .map((status, index) => {
            // Calling off or refusing never looks like the thing to press.
            const undoing = status === 'cancelled' || status === 'rejected'
            const main = index === 0 && !undoing
            return (
              <Pressable
                key={status}
                style={({ pressed }) => [main ? styles.primary : styles.secondary, pressed && styles.pressed]}
                onPress={() => change(status)}
                disabled={busy !== null}
                accessibilityRole="button"
              >
                <Text style={main ? styles.primaryText : undoing ? styles.dangerText : styles.secondaryText}>
                  {busy === status ? '…' : copy.actions[status]}
                </Text>
              </Pressable>
            )
          })}
      </View>
    </ScrollView>
  )
}

function Row({ label, value }: { label: string; value: string }) {
  return (
    <View style={styles.row}>
      <Text style={styles.label}>{label}</Text>
      <Text style={styles.value}>{value}</Text>
    </View>
  )
}

const styles = StyleSheet.create({
  screen: { padding: space(5), gap: space(4) },
  row: { gap: space(1) },
  label: { fontSize: 13, color: colors.inkFaint },
  value: { fontSize: 17, color: colors.ink },
  actions: { marginTop: space(4), gap: space(3) },
  primary: { minHeight: 50, paddingVertical: space(2), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  primaryText: { color: colors.onPine, fontSize: 17, fontWeight: '600' },
  secondary: {
    minHeight: 50, paddingVertical: space(2),
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.lineStrong,
    backgroundColor: colors.surface,
  },
  secondaryText: { color: colors.ink, fontSize: 17 },
  dangerText: { color: colors.danger, fontSize: 17 },
  pressed: { opacity: 0.85 },
  error: { color: colors.danger, fontSize: 14 },
})
