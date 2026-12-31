import type { ReactNode } from 'react'
import { Pressable, StyleSheet, Text, TextInput, type TextInputProps, View } from 'react-native'

import { DoneInput } from '@/components/DoneInput'
import { colors, radius, space } from '@/lib/theme'

// The pieces every cabinet form is made of, so the doctor's profile and the
// clinic's card look and behave the same.

export function Field({ label, hint, ...input }: TextInputProps & { label: string; hint?: string }) {
  // A field whose keyboard has no key to close it.
  const Input = input.multiline || input.keyboardType === 'number-pad' || input.keyboardType === 'phone-pad' ? DoneInput : TextInput

  return (
    <View style={styles.field}>
      <Text style={styles.label}>{label}</Text>
      <Input
        placeholderTextColor={colors.inkFaint}
        {...input}
        accessibilityLabel={input.accessibilityLabel ?? label}
        style={[styles.input, input.multiline && styles.multiline]}
      />
      {hint ? <Text style={styles.hint}>{hint}</Text> : null}
    </View>
  )
}

export function Chip({ label, on, onPress, testID }: { label: string; on: boolean; onPress: () => void; testID?: string }) {
  return (
    <Pressable
      onPress={onPress}
      style={[styles.chip, on && styles.chipOn]}
      accessibilityRole="checkbox"
      accessibilityState={{ checked: on }}
      testID={testID}
    >
      <Text style={[styles.chipText, on && styles.chipTextOn]}>{label}</Text>
    </Pressable>
  )
}

export function Button({
  label,
  onPress,
  busy,
  kind = 'primary',
  testID,
}: {
  label: string
  onPress: () => void
  busy?: boolean
  kind?: 'primary' | 'secondary' | 'danger'
  testID?: string
}) {
  return (
    <Pressable
      onPress={onPress}
      disabled={busy}
      accessibilityRole="button"
      testID={testID}
      style={({ pressed }) => [
        styles.button,
        kind === 'primary' ? styles.primary : styles.secondary,
        kind === 'primary' && (pressed || busy) && styles.primaryPressed,
        kind !== 'primary' && (pressed || busy) && styles.secondaryPressed,
      ]}
    >
      <Text style={[styles.buttonText, kind === 'primary' ? styles.primaryText : kind === 'danger' ? styles.dangerText : styles.secondaryText]}>
        {label}
      </Text>
    </Pressable>
  )
}

export function Badge({ label, tone }: { label: string; tone: 'ok' | 'wait' | 'bad' | 'plain' }) {
  return <Text style={[styles.badge, styles[tone]]}>{label}</Text>
}

export function Section({ title, children }: { title: string; children: ReactNode }) {
  return (
    <View style={styles.section}>
      <Text style={styles.heading}>{title}</Text>
      {children}
    </View>
  )
}

export const moderationTone = (status: string) => (status === 'approved' ? 'ok' : status === 'rejected' ? 'bad' : 'wait')

export const formStyles = StyleSheet.create({
  screen: { padding: space(5), gap: space(4), paddingBottom: space(12) },
  card: { padding: space(4), gap: space(3), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, backgroundColor: colors.surface },
  lead: { fontSize: 15, color: colors.inkSoft, lineHeight: 21 },
  muted: { fontSize: 14, color: colors.inkFaint, lineHeight: 20 },
  title: { fontSize: 16, fontWeight: '600', color: colors.ink },
  error: { fontSize: 14, color: colors.danger, lineHeight: 20 },
  saved: { fontSize: 14, color: colors.pineStrong },
  row: { flexDirection: 'row', flexWrap: 'wrap', gap: space(2) },
  link: { fontSize: 15, color: colors.pine, paddingVertical: space(1) },
})

const styles = StyleSheet.create({
  field: { gap: space(1.5) },
  label: { fontSize: 14, color: colors.inkSoft },
  input: {
    minHeight: 48,
    paddingHorizontal: space(3),
    paddingVertical: space(2.5),
    borderWidth: 1,
    borderColor: colors.lineStrong,
    borderRadius: radius.md,
    backgroundColor: colors.surface,
    fontSize: 16,
    color: colors.ink,
  },
  multiline: { minHeight: 110, textAlignVertical: 'top' },
  hint: { fontSize: 13, color: colors.inkFaint, lineHeight: 18 },
  chip: { paddingHorizontal: space(3), paddingVertical: space(2), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg, backgroundColor: colors.surface },
  chipOn: { borderColor: colors.pine, backgroundColor: colors.pineTint },
  chipText: { fontSize: 14, color: colors.ink },
  chipTextOn: { color: colors.pineStrong },
  button: { minHeight: 48, paddingHorizontal: space(5), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md },
  primary: { backgroundColor: colors.pine },
  primaryPressed: { backgroundColor: colors.pineStrong },
  secondary: { borderWidth: 1, borderColor: colors.lineStrong, backgroundColor: colors.surface },
  secondaryPressed: { backgroundColor: colors.sand },
  buttonText: { fontSize: 16, fontWeight: '600' },
  primaryText: { color: colors.onPine },
  secondaryText: { color: colors.ink },
  dangerText: { color: colors.danger },
  badge: { alignSelf: 'flex-start', overflow: 'hidden', paddingHorizontal: space(2.5), paddingVertical: space(1), borderRadius: radius.lg, fontSize: 12 },
  ok: { backgroundColor: colors.pineTint, color: colors.pineStrong },
  wait: { backgroundColor: colors.warnTint, color: colors.warn },
  bad: { backgroundColor: colors.dangerTint, color: colors.danger },
  plain: { backgroundColor: colors.sand, color: colors.inkSoft },
  section: { gap: space(3), marginTop: space(2) },
  heading: { fontSize: 20, fontWeight: '600', color: colors.ink },
})
