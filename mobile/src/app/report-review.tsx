import { Stack, router, useLocalSearchParams } from 'expo-router'
import { useState } from 'react'
import { Pressable, StyleSheet, Text, TextInput } from 'react-native'

import { KEYBOARD_DONE } from '@/components/KeyboardDone'
import { FormScroll } from '@/components/FormScroll'
import { useGraphQLMutation } from '@/api/query'
import { REPORT_REVIEW } from '@/api/documents'
import type { ReportReviewMutation, ReportReviewMutationVariables } from '@/api/generated/types'
import { notify } from '@/lib/dialog'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

// The reasons ReviewReport knows, in the site's order.
const REASONS = ['personal_data', 'offensive', 'not_a_visit', 'spam', 'other'] as const

type Params = { reviewId: string; author: string }

// Reporting a review (App Store 1.2), signed in or not. The review stays up
// until a moderator looks; the server decides everything else.
export default function ReportReviewScreen() {
  const params = useLocalSearchParams<Params>()
  const { copy } = useSession()
  const text = copy.reportReview
  const report = useGraphQLMutation<ReportReviewMutation, ReportReviewMutationVariables>(REPORT_REVIEW, [])
  const [reason, setReason] = useState<string | null>(null)
  const [comment, setComment] = useState('')
  const [error, setError] = useState<string | null>(null)

  const submit = async () => {
    if (!reason) return setError(text.chooseReason)
    setError(null)
    const data = await report
      .mutateAsync({ input: { reviewId: params.reviewId, reason, comment: comment.trim() || undefined } })
      .catch(() => null)
    const result = data?.reportReview
    if (result?.success) {
      notify(text.thanks)
      return router.back()
    }
    const failure = result?.errors[0]
    if (failure?.code === 'REVIEW_NOT_FOUND') return setError(text.gone)
    setError(failure?.field === 'comment' ? text.commentNeeded : text.failed)
  }

  return (
    <FormScroll toEnd contentContainerStyle={styles.screen}>
      <Stack.Screen options={{ title: text.title }} />
      {params.author ? <Text style={styles.about}>{text.about(params.author)}</Text> : null}

      <Text style={styles.label}>{text.reason}</Text>
      {REASONS.map((value) => {
        const [title, hint] = text.reasons[value]
        const chosen = reason === value
        return (
          <Pressable
            key={value}
            onPress={() => {
              setReason(value)
              setError(null)
            }}
            style={[styles.choice, chosen && styles.choiceOn]}
            accessibilityRole="radio"
            accessibilityState={{ checked: chosen }}
            testID={`report-reason-${value}`}
          >
            <Text style={styles.choiceTitle}>{title}</Text>
            <Text style={styles.choiceHint}>{hint}</Text>
          </Pressable>
        )
      })}

      <Text style={styles.label}>{text.comment}</Text>
      <TextInput
        style={styles.input}
        value={comment}
        onChangeText={setComment}
        placeholder={text.commentPlaceholder}
        placeholderTextColor={colors.inkFaint}
        maxLength={2000}
        accessibilityLabel={text.comment}
        multiline
        inputAccessoryViewID={KEYBOARD_DONE}
      />
      <Text style={styles.note}>{text.note}</Text>

      {error ? <Text style={styles.error}>{error}</Text> : null}

      <Pressable
        style={({ pressed }) => [styles.primary, (pressed || report.isPending) && styles.primaryPressed]}
        onPress={submit}
        disabled={report.isPending}
        accessibilityRole="button"
        testID="report-submit"
      >
        <Text style={styles.primaryText}>{text.submit}</Text>
      </Pressable>
    </FormScroll>
  )
}

const styles = StyleSheet.create({
  screen: { padding: space(5), gap: space(2), paddingBottom: space(12) },
  about: { fontSize: 15, color: colors.inkSoft },
  label: { marginTop: space(3), fontSize: 14, color: colors.inkSoft },
  choice: { padding: space(3), gap: space(1), borderWidth: 1, borderColor: colors.line, borderRadius: radius.md, backgroundColor: colors.surface },
  choiceOn: { borderColor: colors.pine, backgroundColor: colors.pineTint },
  choiceTitle: { fontSize: 15, fontWeight: '600', color: colors.ink },
  choiceHint: { fontSize: 13, color: colors.inkFaint },
  input: { minHeight: 100, padding: space(3), borderWidth: 1, borderColor: colors.lineStrong, borderRadius: radius.md, backgroundColor: colors.surface, fontSize: 16, color: colors.ink, textAlignVertical: 'top' },
  note: { fontSize: 13, color: colors.inkFaint, lineHeight: 18 },
  error: { fontSize: 14, color: colors.danger },
  primary: { marginTop: space(4), minHeight: 50, paddingVertical: space(2), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  primaryPressed: { backgroundColor: colors.pineStrong },
  primaryText: { color: colors.onPine, fontSize: 17, fontWeight: '600' },
})
