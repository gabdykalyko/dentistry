import { Stack, router, useLocalSearchParams } from 'expo-router'
import { useState } from 'react'
import { KeyboardAvoidingView, Platform, Pressable, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native'

import { KEYBOARD_DONE, KeyboardDone } from '@/components/KeyboardDone'
import { NetworkError } from '@/api/client'
import { keys, useGraphQLMutation } from '@/api/query'
import { CREATE_REQUEST } from '@/api/documents'
import type { CreateRequestMutation, CreateRequestMutationVariables } from '@/api/generated/types'
import { formatWhen } from '@/lib/format'
import { LegalNote } from '@/components/LegalNote'
import { succeeded } from '@/lib/haptics'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

type Params = { dentistId: string; clinicId: string; at: string; dentistName: string; clinicName: string }

// From a tapped time to a request. Booking needs an account (beta: the
// Telegram sign-in); without one the screen sends to /login, which comes back
// here once signed in.
export default function BookScreen() {
  const params = useLocalSearchParams<Params>()
  const { signedIn, copy, locale } = useSession()
  const text = copy.booking
  // A new request shows in the patient's visits, and the time is no longer free.
  const create = useGraphQLMutation<CreateRequestMutation, CreateRequestMutationVariables>(CREATE_REQUEST, [
    keys.myRequests,
    keys.dentistCards,
    ['slots'],
    ['dentist'],
  ])
  const [comment, setComment] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const [done, setDone] = useState(false)

  const message = (code?: string | null) =>
    (code && (text.errors[code] ?? copy.errors[code])) || copy.errors.generic

  const run = async (action: () => Promise<void>) => {
    setBusy(true)
    setError(null)
    try {
      await action()
    } catch (failure) {
      setError(failure instanceof NetworkError ? copy.errors.network : copy.errors.generic)
    }
    setBusy(false)
  }

  const book = () =>
    run(async () => {
      const data = await create.mutateAsync({
        input: {
          dentistProfileId: params.dentistId,
          clinicId: params.clinicId,
          requestedAt: params.at,
          comment: comment.trim() || undefined,
        },
      })
      const result = data.createAppointmentRequest
      const failure = result?.errors[0]?.code
      if (failure || !result?.appointment) return setError(message(failure))

      succeeded()
      setDone(true)
    })

  if (done) {
    return (
      <View style={styles.center}>
        <Stack.Screen options={{ title: text.title }} />
        <Text style={styles.doneTitle}>{text.done}</Text>
        <Text style={styles.soft}>{text.doneBody}</Text>
        <Pressable
          style={styles.primary}
          onPress={() => {
            router.dismissAll()
            router.navigate('/visits')
          }}
          accessibilityRole="button"
        >
          <Text style={styles.primaryText}>{text.toVisits}</Text>
        </Pressable>
      </View>
    )
  }


  return (
    <KeyboardAvoidingView style={styles.flex} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
      <ScrollView contentContainerStyle={styles.screen} keyboardShouldPersistTaps="handled">
        <Stack.Screen options={{ title: text.title }} />

        <View style={styles.summary}>
          <Text style={styles.when}>{formatWhen(params.at, locale)}</Text>
          <Text style={styles.body}>{params.dentistName}</Text>
          <Text style={styles.soft}>{params.clinicName}</Text>
        </View>

        {!signedIn ? <Text style={styles.signInFirst}>{text.signInFirst}</Text> : null}

        <Field label={text.comment}>
          <TextInput
            style={[styles.input, styles.multiline]}
            value={comment}
            onChangeText={setComment}
            placeholder={text.commentPlaceholder}
            placeholderTextColor={colors.inkFaint}
            multiline
            accessibilityLabel={text.comment}
            inputAccessoryViewID={KEYBOARD_DONE}
          />
        </Field>

        {error ? (
          <Text style={styles.error} accessibilityRole="alert">
            {error}
          </Text>
        ) : null}

        <Pressable
          style={({ pressed }) => [styles.primary, (pressed || busy) && styles.primaryPressed]}
          onPress={signedIn ? book : () => router.push({ pathname: '/login', params: { start: '1' } })}
          disabled={busy}
          accessibilityRole="button"
          testID="book-submit"
        >
          <Text style={styles.primaryText}>{!signedIn ? copy.telegramButton : busy ? text.sending : text.submit}</Text>
        </Pressable>
        <LegalNote />
      </ScrollView>
      <KeyboardDone />
    </KeyboardAvoidingView>
  )
}

function Field({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <View style={styles.field}>
      <Text style={styles.label}>{label}</Text>
      {children}
    </View>
  )
}

const styles = StyleSheet.create({
  flex: { flex: 1 },
  screen: { padding: space(5), gap: space(1), paddingBottom: space(12) },
  center: { flex: 1, alignItems: 'center', justifyContent: 'center', padding: space(8), gap: space(4) },
  summary: { padding: space(4), gap: space(1), marginBottom: space(3), borderRadius: radius.lg, backgroundColor: colors.pineTint },
  when: { fontSize: 18, fontWeight: '600', color: colors.pineStrong },
  body: { fontSize: 16, color: colors.ink },
  soft: { fontSize: 15, color: colors.inkSoft, textAlign: 'center' },
  doneTitle: { fontSize: 24, fontWeight: '600', color: colors.ink },
  field: { marginBottom: space(3) },
  label: { marginBottom: space(1.5), fontSize: 14, color: colors.inkSoft },
  input: { minHeight: 48, paddingHorizontal: space(4), borderWidth: 1, borderColor: colors.lineStrong, borderRadius: radius.md, backgroundColor: colors.surface, fontSize: 16, color: colors.ink },
  multiline: { minHeight: 80, paddingTop: space(3), textAlignVertical: 'top' },
  signInFirst: { marginBottom: space(3), fontSize: 15, lineHeight: 21, color: colors.inkSoft },
  error: { marginBottom: space(3), fontSize: 14, color: colors.danger },
  primary: { minHeight: 50, paddingVertical: space(2), paddingHorizontal: space(8), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  primaryPressed: { backgroundColor: colors.pineStrong },
  primaryText: { color: colors.onPine, fontSize: 17, fontWeight: '600' },
})
