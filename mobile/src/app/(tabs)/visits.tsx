import { Link, useFocusEffect } from 'expo-router'
import { useCallback, useState } from 'react'
import { FlatList, Pressable, RefreshControl, StyleSheet, Text, View } from 'react-native'

import { graphql } from '@/api/client'
import { MY_REQUESTS } from '@/api/documents'
import type { MyRequestsQuery } from '@/api/generated/types'
import { StatusBadge } from '@/components/StatusBadge'
import { formatWhen } from '@/lib/format'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

type Visit = MyRequestsQuery['myAppointmentRequests'][number]

// The patient's own requests and visits, soonest first.
export default function VisitsScreen() {
  const { token, copy, locale } = useSession()
  const [visits, setVisits] = useState<Visit[]>([])
  const [loading, setLoading] = useState(false)

  const load = useCallback(async () => {
    if (!token) return
    setLoading(true)
    const data = await graphql<MyRequestsQuery>(MY_REQUESTS, undefined, token).catch(() => null)
    setVisits([...(data?.myAppointmentRequests ?? [])].sort((a, b) => b.requestedAt.localeCompare(a.requestedAt)))
    setLoading(false)
  }, [token])

  useFocusEffect(
    useCallback(() => {
      load()
    }, [load]),
  )

  if (!token) {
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
      data={visits}
      keyExtractor={(visit) => visit.id}
      contentContainerStyle={styles.list}
      refreshControl={<RefreshControl refreshing={loading} onRefresh={load} tintColor={colors.pine} />}
      ListEmptyComponent={loading ? null : <Text style={[styles.soft, styles.empty]}>{copy.visits.empty}</Text>}
      renderItem={({ item }) => (
        <View style={styles.card}>
          <View style={styles.row}>
            <Text style={styles.when}>{formatWhen(item.requestedAt, locale)}</Text>
            <StatusBadge status={item.status} />
          </View>
          <Text style={styles.name}>{item.dentistProfile.fullName}</Text>
          <Text style={styles.faint}>{item.clinic.name}</Text>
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
  primary: { height: 48, paddingHorizontal: space(8), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  primaryText: { color: '#fff', fontSize: 16, fontWeight: '600' },
})
