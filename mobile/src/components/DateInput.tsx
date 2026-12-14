import DateTimePicker from '@react-native-community/datetimepicker'
import { useState } from 'react'
import { Platform, Pressable, StyleSheet, Text } from 'react-native'

import { formatNumericDate } from '@/lib/format'
import { colors, radius, space } from '@/lib/theme'

// A date field. iOS shows a compact picker inline; Android opens its dialog on
// demand. The web build has DateInput.web.tsx, a plain <input type="date">.
export function DateInput({
  value,
  onChange,
  minimum,
  maximum,
  locale,
}: {
  value: Date
  onChange: (date: Date) => void
  minimum?: Date
  maximum?: Date
  locale: string
}) {
  const [open, setOpen] = useState(false)

  if (Platform.OS === 'ios') {
    return (
      <DateTimePicker
        value={value}
        mode="date"
        display="compact"
        minimumDate={minimum}
        maximumDate={maximum}
        locale={locale === 'kk' ? 'kk-KZ' : 'ru-RU'}
        onChange={(_, date) => date && onChange(date)}
      />
    )
  }

  return (
    <>
      <Pressable onPress={() => setOpen(true)} style={styles.button} accessibilityRole="button">
        <Text style={styles.text}>{formatNumericDate(value)}</Text>
      </Pressable>
      {open ? (
        <DateTimePicker
          value={value}
          mode="date"
          minimumDate={minimum}
          maximumDate={maximum}
          onChange={(_, date) => {
            setOpen(false)
            if (date) onChange(date)
          }}
        />
      ) : null}
    </>
  )
}

// A one-off "pick a date" (the card's «Выбрать дату»): the system picker,
// inline on iOS, a dialog on Android. Answers the date, or undefined when
// dismissed.
export function DatePrompt({
  minimum,
  maximum,
  locale,
  onPick,
}: {
  minimum: Date
  maximum: Date
  locale: string
  onPick: (date?: Date) => void
}) {
  return (
    <DateTimePicker
      value={minimum}
      mode="date"
      display={Platform.OS === 'ios' ? 'inline' : 'default'}
      minimumDate={minimum}
      maximumDate={maximum}
      locale={locale === 'kk' ? 'kk-KZ' : 'ru-RU'}
      onChange={(event, date) => onPick(event.type === 'set' ? date : undefined)}
    />
  )
}

const styles = StyleSheet.create({
  button: { paddingHorizontal: space(3), paddingVertical: space(2), borderWidth: 1, borderColor: colors.lineStrong, borderRadius: radius.md },
  text: { fontSize: 15, color: colors.ink },
})
