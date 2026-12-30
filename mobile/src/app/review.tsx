import { Stack, router, useLocalSearchParams } from 'expo-router'
import { useState } from 'react'
import { Pressable, StyleSheet, Text, TextInput, View } from 'react-native'

import { KEYBOARD_DONE } from '@/components/KeyboardDone'
import { FormScroll } from '@/components/FormScroll'
import { keys, useGraphQLMutation } from '@/api/query'
import { CREATE_REVIEW } from '@/api/documents'
import type { CreateReviewMutation, CreateReviewMutationVariables } from '@/api/generated/types'
import { notify } from '@/lib/dialog'
import { succeeded } from '@/lib/haptics'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

// The same tags the site's form offers (Review::TAGS).
const TAGS = ['painless', 'explained', 'attentive', 'on_time', 'price_as_quoted', 'clean'] as const

type Params = { appointmentId: string; dentistName: string; clinicName: string }

// A review of a completed visit: the visit is the entitlement, so only the
// patient who had it can write one, once.
export default function ReviewScreen() {
  const params = useLocalSearchParams<Params>()
  const { copy } = useSession()
  const text = copy.review
  // A reviewed visit is no longer reviewable.
  const create = useGraphQLMutation<CreateReviewMutation, CreateReviewMutationVariables>(CREATE_REVIEW, [keys.myRequests])
  const [target, setTarget] = useState<'dentist' | 'clinic'>('dentist')
  const [rating, setRating] = useState(0)
  const [tags, setTags] = useState<string[]>([])
  const [body, setBody] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)

  const toggle = (tag: string) => setTags((current) => (current.includes(tag) ? current.filter((t) => t !== tag) : [...current, tag]))

  const submit = async () => {
    setBusy(true)
    setError(null)
    const data = await create
      .mutateAsync({ input: { appointmentId: params.appointmentId, target, rating, tags, body: body.trim() || undefined } })
      .catch(() => null)
    setBusy(false)

    const failure = data?.createReview?.errors[0]?.code
    if (!data?.createReview?.success) return setError((failure && text[failure]) || text.failed)

    succeeded()
    notify(text.thanks)
    router.back()
  }

  return (
    <FormScroll toEnd contentContainerStyle={styles.screen}>
      <Stack.Screen options={{ title: text.title }} />

      <Text style={styles.label}>{text.about}</Text>
      <View style={styles.row}>
        {(['dentist', 'clinic'] as const).map((value) => (
          <Pressable
            key={value}
            onPress={() => setTarget(value)}
            style={[styles.choice, target === value && styles.choiceActive]}
            accessibilityRole="button"
            accessibilityState={{ selected: target === value }}
          >
            <Text style={styles.choiceLabel}>{text[value]}</Text>
            <Text style={styles.choiceName}>{value === 'dentist' ? params.dentistName : params.clinicName}</Text>
          </Pressable>
        ))}
      </View>

      <Text style={styles.label}>{text.rating}</Text>
      <View style={styles.stars}>
        {[1, 2, 3, 4, 5].map((value) => (
          <Pressable key={value} onPress={() => setRating(value)} accessibilityRole="button" accessibilityLabel={copy.stars(value)} accessibilityState={{ selected: value === rating }} hitSlop={6}>
            <Text style={[styles.star, value <= rating && styles.starOn]}>★</Text>
          </Pressable>
        ))}
      </View>

      <Text style={styles.label}>{text.tags}</Text>
      <View style={styles.tags}>
        {TAGS.map((tag) => (
          <Pressable
            key={tag}
            onPress={() => toggle(tag)}
            style={[styles.tag, tags.includes(tag) && styles.tagOn]}
            accessibilityRole="button"
            accessibilityState={{ selected: tags.includes(tag) }}
          >
            <Text style={[styles.tagText, tags.includes(tag) && styles.tagTextOn]}>{copy.profile.tags[tag]}</Text>
          </Pressable>
        ))}
      </View>

      <Text style={styles.label}>{text.body}</Text>
      <TextInput
        style={styles.input}
        value={body}
        onChangeText={setBody}
        placeholder={text.bodyPlaceholder}
        placeholderTextColor={colors.inkFaint}
        accessibilityLabel={text.body}
        multiline
        inputAccessoryViewID={KEYBOARD_DONE}
      />

      {error ? <Text style={styles.error}>{error}</Text> : null}

      <Pressable
        style={({ pressed }) => [styles.primary, (pressed || busy) && styles.primaryPressed]}
        onPress={submit}
        disabled={busy || rating === 0}
        accessibilityRole="button"
      >
        <Text style={styles.primaryText}>{text.submit}</Text>
      </Pressable>
    </FormScroll>
  )
}

const styles = StyleSheet.create({
  screen: { padding: space(5), gap: space(2), paddingBottom: space(12) },
  label: { marginTop: space(3), fontSize: 14, color: colors.inkSoft },
  row: { flexDirection: 'row', gap: space(3) },
  choice: { flex: 1, padding: space(3), gap: space(1), borderWidth: 1, borderColor: colors.line, borderRadius: radius.md, backgroundColor: colors.surface },
  choiceActive: { borderColor: colors.pine, backgroundColor: colors.pineTint },
  choiceLabel: { fontSize: 12, color: colors.inkFaint },
  choiceName: { fontSize: 15, color: colors.ink },
  stars: { flexDirection: 'row', gap: space(2) },
  star: { fontSize: 34, color: colors.line },
  starOn: { color: colors.warn },
  tags: { flexDirection: 'row', flexWrap: 'wrap', gap: space(2) },
  tag: { paddingHorizontal: space(3), paddingVertical: space(2), borderWidth: 1, borderColor: colors.line, borderRadius: radius.lg },
  tagOn: { borderColor: colors.pine, backgroundColor: colors.pineTint },
  tagText: { fontSize: 14, color: colors.inkSoft },
  tagTextOn: { color: colors.pineStrong, fontWeight: '600' },
  input: { minHeight: 100, padding: space(3), borderWidth: 1, borderColor: colors.lineStrong, borderRadius: radius.md, backgroundColor: colors.surface, fontSize: 16, color: colors.ink, textAlignVertical: 'top' },
  error: { fontSize: 14, color: colors.danger },
  primary: { marginTop: space(4), minHeight: 50, paddingVertical: space(2), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  primaryPressed: { backgroundColor: colors.pineStrong },
  primaryText: { color: colors.onPine, fontSize: 17, fontWeight: '600' },
})
