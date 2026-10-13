import DateTimePicker from '@react-native-community/datetimepicker'
import { Stack } from 'expo-router'
import { useCallback, useEffect, useState } from 'react'
import { Platform, Pressable, ScrollView, StyleSheet, Text, View } from 'react-native'

import { graphql } from '@/api/client'
import { ADD_DAY_OFF, MY_SCHEDULE, REMOVE_DAY_OFF } from '@/api/documents'
import type {
  AddDayOffMutation,
  AddDayOffMutationVariables,
  MyScheduleQuery,
  RemoveDayOffMutation,
  RemoveDayOffMutationVariables,
} from '@/api/generated/types'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

type Schedule = NonNullable<MyScheduleQuery['mySchedule']>

// A calendar date as the server wants it, in the phone's own day.
const isoDate = (date: Date) =>
  `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`

export default function ScheduleScreen() {
  const { token, copy, locale } = useSession()
  const [schedule, setSchedule] = useState<Schedule | null>(null)
  const [from, setFrom] = useState(new Date())
  const [to, setTo] = useState(new Date())
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const text = copy.schedule

  const load = useCallback(async () => {
    const data = await graphql<MyScheduleQuery>(MY_SCHEDULE, undefined, token).catch(() => null)
    setSchedule(data?.mySchedule ?? null)
  }, [token])

  useEffect(() => {
    load()
  }, [load])

  const formatDate = (iso: string) =>
    new Intl.DateTimeFormat(locale === 'kk' ? 'kk-KZ' : 'ru-RU', { day: 'numeric', month: 'long' }).format(
      new Date(`${iso}T12:00:00`),
    )

  const add = async () => {
    setBusy(true)
    setError(null)
    const data = await graphql<AddDayOffMutation, AddDayOffMutationVariables>(
      ADD_DAY_OFF,
      { input: { startsOn: isoDate(from), endsOn: isoDate(to < from ? from : to) } },
      token,
    ).catch(() => null)
    if (!data?.addDayOff?.dayOff) setError(text.failed)
    await load()
    setBusy(false)
  }

  const remove = async (id: string) => {
    await graphql<RemoveDayOffMutation, RemoveDayOffMutationVariables>(REMOVE_DAY_OFF, { input: { id } }, token).catch(
      () => null,
    )
    await load()
  }

  return (
    <ScrollView contentContainerStyle={styles.screen}>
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
        <DateField label={text.from} value={from} onChange={setFrom} locale={locale} />
        <DateField label={text.to} value={to < from ? from : to} onChange={setTo} minimum={from} locale={locale} />
        {error ? <Text style={styles.error}>{error}</Text> : null}
        <Pressable
          style={({ pressed }) => [styles.primary, (pressed || busy) && styles.primaryPressed]}
          onPress={add}
          disabled={busy}
          accessibilityRole="button"
        >
          <Text style={styles.primaryText}>{text.add}</Text>
        </Pressable>
      </View>
    </ScrollView>
  )
}

// iOS shows a compact picker inline; Android opens its dialog on demand.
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
  const [open, setOpen] = useState(false)
  const minimumDate = minimum ?? new Date()

  return (
    <View style={styles.dateRow}>
      <Text style={styles.weekday}>{label}</Text>
      {Platform.OS === 'ios' ? (
        <DateTimePicker
          value={value}
          mode="date"
          display="compact"
          minimumDate={minimumDate}
          locale={locale === 'kk' ? 'kk-KZ' : 'ru-RU'}
          onChange={(_, date) => date && onChange(date)}
        />
      ) : (
        <>
          <Pressable onPress={() => setOpen(true)} style={styles.dateButton} accessibilityRole="button">
            <Text style={styles.hours}>{value.toLocaleDateString(locale === 'kk' ? 'kk-KZ' : 'ru-RU')}</Text>
          </Pressable>
          {open ? (
            <DateTimePicker
              value={value}
              mode="date"
              minimumDate={minimumDate}
              onChange={(_, date) => {
                setOpen(false)
                if (date) onChange(date)
              }}
            />
          ) : null}
        </>
      )}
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
  dateButton: { paddingHorizontal: space(3), paddingVertical: space(2), borderWidth: 1, borderColor: colors.lineStrong, borderRadius: radius.md },
  error: { color: colors.danger, fontSize: 14 },
  primary: { marginTop: space(2), height: 48, alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  primaryPressed: { backgroundColor: colors.pineStrong },
  primaryText: { color: '#fff', fontSize: 16, fontWeight: '600' },
})
