import { Link, Stack, router, useLocalSearchParams } from 'expo-router'
import { useState } from 'react'
import { Pressable, StyleSheet, Text, TextInput, View } from 'react-native'

import { KEYBOARD_DONE } from '@/components/KeyboardDone'
import { FormScroll } from '@/components/FormScroll'
import { useGraphQLMutation } from '@/api/query'
import { REPORT_CASE } from '@/api/documents'
import type { ReportCaseMutation, ReportCaseMutationVariables } from '@/api/generated/types'
import { notify } from '@/lib/dialog'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

// The reasons CaseReport knows, in the site's order.
const REASONS = ['identifiable', 'no_consent', 'not_own_work', 'misleading', 'other'] as const

type Params = { caseId: string; title: string }

// Reporting a published case (App Store 1.2), the same report as the site's
// /cases/:id/report/new. A privacy reason takes the case down at once, so the
// server wants an account for it; the server decides everything else.
export default function ReportCaseScreen() {
  const params = useLocalSearchParams<Params>()
  const { copy, signedIn } = useSession()
  const text = copy.reportCase
  const report = useGraphQLMutation<ReportCaseMutation, ReportCaseMutationVariables>(REPORT_CASE, [['dentist']])
  const [reason, setReason] = useState<string | null>(null)
  const [comment, setComment] = useState('')
  const [error, setError] = useState<string | null>(null)

  const submit = async () => {
    if (!reason) return setError(text.chooseReason)
    setError(null)
    const data = await report
      .mutateAsync({ input: { caseId: params.caseId, reason, comment: comment.trim() || undefined } })
      .catch(() => null)
    const result = data?.reportCase
    if (result?.success) {
      notify(text.thanks)
      return router.back()
    }
    const failure = result?.errors[0]
    if (failure?.code === 'CASE_NOT_FOUND') return setError(text.gone)
    if (failure?.code === 'TOO_MANY_REPORTS') return setError(text.tooMany)
    setError(failure?.field === 'comment' ? text.commentNeeded : text.failed)
  }

  if (!signedIn) {
    return (
      <View style={styles.center}>
        <Stack.Screen options={{ title: text.title }} />
        <Text style={styles.about}>{text.signIn}</Text>
        <Link href="/login" asChild>
          <Pressable style={styles.primary} accessibilityRole="button">
            <Text style={styles.primaryText}>{copy.signInPrompt}</Text>
          </Pressable>
        </Link>
      </View>
    )
  }

  return (
    <FormScroll toEnd contentContainerStyle={styles.screen}>
      <Stack.Screen options={{ title: text.title }} />
      {params.title ? <Text style={styles.about}>{text.about(params.title)}</Text> : null}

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
            testID={`case-report-reason-${value}`}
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
        testID="case-report-submit"
      >
        <Text style={styles.primaryText}>{text.submit}</Text>
      </Pressable>
    </FormScroll>
  )
}

const styles = StyleSheet.create({
  screen: { padding: space(5), gap: space(2), paddingBottom: space(12) },
  center: { flex: 1, justifyContent: 'center', padding: space(8), gap: space(4) },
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
