import { Link, Redirect, Tabs } from 'expo-router'
import { useMemo, useState } from 'react'
import { FlatList, Pressable, RefreshControl, ScrollView, StyleSheet, Text, View } from 'react-native'

import { StatusBadge } from '@/components/StatusBadge'
import { SignInFirst } from '@/components/SignInFirst'
import { formatWhen } from '@/lib/format'
import { useIncomingRequests } from '@/lib/requests'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

export default function Inbox() {
  const { signedIn, copy, locale, isProfessional, user } = useSession()
  // The schedule and the cases are a doctor's own; a clinic's admin has neither.
  const isDoctor = Boolean(user?.dentistProfile)
  const { requests, loading, error, reload } = useIncomingRequests()
  const [dentistId, setDentistId] = useState<string | null>(null)

  // A clinic admin sees every dentist's requests; when there is more than one
  // dentist, they can narrow the list to one.
  const dentists = useMemo(() => {
    const byId = new Map(requests.map((request) => [request.dentistProfile.id, request.dentistProfile.fullName]))
    return [...byId.entries()].sort(([, a], [, b]) => a.localeCompare(b))
  }, [requests])
  const shown = dentistId ? requests.filter((request) => request.dentistProfile.id === dentistId) : requests

  if (!signedIn) return <SignInFirst />
  if (!isProfessional) return <Redirect href="/" />

  return (
    <>
      <Tabs.Screen
        options={{
          title: copy.inbox,
          headerLeftContainerStyle: { paddingLeft: space(4) },
          headerRightContainerStyle: { paddingRight: space(4) },
          headerLeft: !isDoctor ? undefined : () => (
            <Link href="/schedule" asChild>
              <Pressable accessibilityRole="button" hitSlop={12}>
                <Text style={styles.headerAction} maxFontSizeMultiplier={1.4}>{copy.schedule.title}</Text>
              </Pressable>
            </Link>
          ),
          headerRight: !isDoctor ? undefined : () => (
            <View style={styles.headerActions}>
              <Link href="/cases/new" asChild>
                <Pressable accessibilityRole="button" hitSlop={12}>
                  <Text style={styles.headerAction} maxFontSizeMultiplier={1.4}>+ {copy.cases.add}</Text>
                </Pressable>
              </Link>
            </View>
          ),
        }}
      />
      {dentists.length > 1 ? (
        <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.filters}>
          {[[null, copy.allDentists] as const, ...dentists].map(([id, name]) => (
            <Pressable
              key={id ?? 'all'}
              onPress={() => setDentistId(id)}
              style={[styles.filter, dentistId === id && styles.filterActive]}
              accessibilityRole="button"
              accessibilityState={{ selected: dentistId === id }}
            >
              <Text style={[styles.filterText, dentistId === id && styles.filterTextActive]}>{name}</Text>
            </Pressable>
          ))}
        </ScrollView>
      ) : null}
      <FlatList
        data={shown}
        keyExtractor={(request) => request.id}
        contentContainerStyle={styles.list}
        refreshControl={<RefreshControl refreshing={loading} onRefresh={reload} tintColor={colors.pine} />}
        ListEmptyComponent={
          loading ? undefined : (
            <View style={styles.empty}>
              <Text style={styles.emptyText}>{error ?? copy.empty}</Text>
              {error ? (
                <Pressable onPress={reload} accessibilityRole="button">
                  <Text style={styles.retry}>{copy.retry}</Text>
                </Pressable>
              ) : null}
            </View>
          )
        }
        renderItem={({ item }) => (
          <Link href={{ pathname: '/request/[id]', params: { id: item.id } }} asChild>
            <Pressable style={styles.card} accessibilityRole="button" testID="inbox-request">
              <View style={styles.cardTop}>
                <Text style={styles.when}>{formatWhen(item.requestedAt, locale)}</Text>
                <StatusBadge status={item.status} />
              </View>
              <Text style={styles.patient}>{item.patientName ?? '—'}</Text>
              <Text style={styles.meta}>
                {item.dentistProfile.fullName} · {item.clinic.name}
              </Text>
            </Pressable>
          </Link>
        )}
      />
    </>
  )
}

const styles = StyleSheet.create({
  list: { padding: space(4), gap: space(3) },
  filters: { paddingHorizontal: space(4), paddingTop: space(3), gap: space(2) },
  filter: { paddingHorizontal: space(3.5), paddingVertical: space(2), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, backgroundColor: colors.surface },
  filterActive: { borderColor: colors.pine, backgroundColor: colors.pineTint },
  filterText: { fontSize: 14, color: colors.inkSoft },
  filterTextActive: { color: colors.pineStrong, fontWeight: '600' },
  headerActions: { flexDirection: 'row', gap: space(5) },
  headerAction: { color: colors.pine, fontSize: 16 },
  card: {
    padding: space(4),
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.lg,
    backgroundColor: colors.surface,
    gap: space(1.5),
  },
  cardTop: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', gap: space(2) },
  when: { flexShrink: 1, fontSize: 15, fontWeight: '600', color: colors.ink },
  patient: { fontSize: 17, color: colors.ink },
  meta: { fontSize: 14, color: colors.inkFaint },
  empty: { alignItems: 'center', paddingTop: space(16), gap: space(3) },
  emptyText: { textAlign: 'center', color: colors.inkSoft, fontSize: 15, lineHeight: 22 },
  retry: { color: colors.pine, fontSize: 16, fontWeight: '500' },
})
