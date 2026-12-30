import { Stack } from 'expo-router'
import { useState } from 'react'
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native'

import { keys, useGraphQL, useGraphQLMutation } from '@/api/query'
import { ADD_DAY_OFF, MY_SCHEDULE, REMOVE_DAY_OFF } from '@/api/documents'
import type {
  AddDayOffMutation,
  AddDayOffMutationVariables,
  MyScheduleQuery,
  RemoveDayOffMutation,
  RemoveDayOffMutationVariables,
} from '@/api/generated/types'
import { DateInput } from '@/components/DateInput'
import { usePullToRefresh } from '@/components/pull-to-refresh'
import { formatDay, formatWhen } from '@/lib/format'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

type Schedule = NonNullable<MyScheduleQuery['mySchedule']>

// A calendar date as the server wants it, in the phone's own day.
const isoDate = (date: Date) =>
  `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`

export default function ScheduleScreen() {
  const { copy, locale } = useSession()
  const query = useGraphQL<MyScheduleQuery>(keys.mySchedule, MY_SCHEDULE)
  const schedule: Schedule | null = query.data?.mySchedule ?? null
  const refreshControl = usePullToRefresh(query.refetch)
  // A day off takes its times out of every listing and profile.
  const stale = [keys.mySchedule, keys.dentistCards, ['slots'], ['dentist']]
  const addDayOff = useGraphQLMutation<AddDayOffMutation, AddDayOffMutationVariables>(ADD_DAY_OFF, stale)
  const removeDayOff = useGraphQLMutation<RemoveDayOffMutation, RemoveDayOffMutationVariables>(REMOVE_DAY_OFF, stale)
  const [from, setFrom] = useState(new Date())
  const [to, setTo] = useState(new Date())
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  // Visits already booked on the chosen days: listed, and asked about.
  const [affected, setAffected] = useState<NonNullable<AddDayOffMutation['addDayOff']>['affected']>([])
  const text = copy.schedule

  const formatDate = (iso: string) => formatDay(iso, locale, { month: 'long' })

  const add = async (keepAppointments = false) => {
    setBusy(true)
    setError(null)
    const data = await addDayOff
      .mutateAsync({ input: { startsOn: isoDate(from), endsOn: isoDate(to < from ? from : to), keepAppointments } })
      .catch(() => null)
    const booked = data?.addDayOff?.affected ?? []
    setAffected(booked)
    if (!data?.addDayOff?.dayOff && !booked.length) setError(text.failed)
    setBusy(false)
  }

  // Other dates, other visits: the question is asked again.
  const pick = (set: (date: Date) => void) => (date: Date) => {
    setAffected([])
    set(date)
  }

  const remove = async (id: string) => {
    await removeDayOff.mutateAsync({ input: { id } }).catch(() => null)
  }

  return (
    <ScrollView contentContainerStyle={styles.screen} refreshControl={refreshControl}>
      <Stack.Screen options={{ title: text.title }} />

      <Text style={styles.heading}>{text.hours}</Text>
      {schedule?.clinics.length ? (
        schedule.clinics.map((clinic) => (
          <View key={clinic.clinicId} style={styles.card}>
            <Text style={styles.clinic}>{clinic.clinicName}</Text>
            {clinic.hours.length ? (
              clinic.hours.map((hours) => (
                <View key={`${hours.weekday}-${hours.startsAt}`} style={styles.hoursRow}>
                  <Text style={styles.weekday}>{text.weekdays[hours.weekday]}</Text>
                  <Text style={styles.hours}>
                    {hours.startsAt}–{hours.endsAt}
                  </Text>
                </View>
              ))
            ) : (
              <Text style={styles.muted}>{text.noHours}</Text>
            )}
          </View>
        ))
      ) : (
        <Text style={styles.muted}>{text.noHours}</Text>
      )}

      <Text style={styles.heading}>{text.daysOff}</Text>
      <Text style={styles.muted}>{text.hint}</Text>
      {schedule?.daysOff.length ? (
        schedule.daysOff.map((dayOff) => (
          <View key={dayOff.id} style={styles.dayOff}>
            <Text style={styles.hours}>
              {dayOff.startsOn === dayOff.endsOn
                ? formatDate(dayOff.startsOn)
                : `${formatDate(dayOff.startsOn)} — ${formatDate(dayOff.endsOn)}`}
            </Text>
            <Pressable onPress={() => remove(dayOff.id)} accessibilityRole="button" hitSlop={8}>
              <Text style={styles.remove}>{text.remove}</Text>
            </Pressable>
          </View>
        ))
      ) : (
        <Text style={styles.muted}>{text.noDaysOff}</Text>
      )}

      <View style={styles.card}>
        <DateField label={text.from} value={from} onChange={pick(setFrom)} locale={locale} />
        <DateField label={text.to} value={to < from ? from : to} onChange={pick(setTo)} minimum={from} locale={locale} />
        {error ? <Text style={styles.error}>{error}</Text> : null}
        {affected.length ? (
          <View style={styles.affected}>
            <Text style={styles.error}>{text.affected}</Text>
            {affected.map((visit) => (
              <Text key={visit.id} style={styles.hours}>
                {formatWhen(visit.requestedAt, locale)} · {visit.patientName} · {visit.clinic.name}
              </Text>
            ))}
            <Text style={styles.muted}>{text.affectedHint}</Text>
          </View>
        ) : null}
        <Pressable
          style={({ pressed }) => [styles.primary, (pressed || busy) && styles.primaryPressed]}
          onPress={() => add(affected.length > 0)}
          disabled={busy}
          accessibilityRole="button"
        >
          <Text style={styles.primaryText}>{affected.length ? text.addAnyway : text.add}</Text>
        </Pressable>
      </View>
    </ScrollView>
  )
}

function DateField({
  label,
  value,
  onChange,
  minimum,
  locale,
}: {
  label: string
  value: Date
  onChange: (date: Date) => void
  minimum?: Date
  locale: string
}) {
  return (
    <View style={styles.dateRow}>
      <Text style={styles.weekday}>{label}</Text>
      <DateInput value={value} onChange={onChange} minimum={minimum ?? new Date()} locale={locale} />
    </View>
  )
}

const styles = StyleSheet.create({
  screen: { padding: space(5), gap: space(3), paddingBottom: space(12) },
  heading: { marginTop: space(3), fontSize: 20, fontWeight: '600', color: colors.ink },
  card: { padding: space(4), gap: space(2), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, backgroundColor: colors.surface },
  clinic: { fontSize: 16, fontWeight: '600', color: colors.ink, marginBottom: space(1) },
  hoursRow: { flexDirection: 'row', gap: space(4) },
  weekday: { width: 56, fontSize: 15, color: colors.inkFaint },
  hours: { fontSize: 15, color: colors.ink },
  muted: { fontSize: 14, color: colors.inkSoft, lineHeight: 20 },
  affected: { gap: space(2) },
  dayOff: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingVertical: space(3),
    borderBottomWidth: 1,
    borderBottomColor: colors.line,
  },
  remove: { fontSize: 14, color: colors.danger },
  dateRow: { flexDirection: 'row', alignItems: 'center', gap: space(3), minHeight: 44 },
  error: { color: colors.danger, fontSize: 14 },
  primary: { marginTop: space(2), minHeight: 48, paddingVertical: space(2), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  primaryPressed: { backgroundColor: colors.pineStrong },
  primaryText: { color: colors.onPine, fontSize: 16, fontWeight: '600' },
})
