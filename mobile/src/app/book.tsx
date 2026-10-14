import { Link, Stack, router, useLocalSearchParams } from 'expo-router'
import { useState } from 'react'
import { KeyboardAvoidingView, Platform, Pressable, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native'

import { graphql, NetworkError } from '@/api/client'
import { CONFIRM_PHONE_CODE, CREATE_REQUEST } from '@/api/documents'
import type {
  ConfirmPhoneCodeMutation,
  ConfirmPhoneCodeMutationVariables,
  CreateRequestMutation,
  CreateRequestMutationVariables,
} from '@/api/generated/types'
import { formatWhen } from '@/lib/format'
import { LegalNote } from '@/components/LegalNote'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

type Params = { dentistId: string; clinicId: string; at: string; dentistName: string; clinicName: string }

// From a tapped time to a request: a signed-in patient confirms; anyone else
// gives a name and proves the phone with a code, and the booking makes their
// account (the app keeps the token it returns).
export default function BookScreen() {
  const params = useLocalSearchParams<Params>()
  const { token, user, copy, locale, requestCode, adopt } = useSession()
  const text = copy.booking
  const [name, setName] = useState(user ? [user.firstName, user.lastName].filter(Boolean).join(' ') : '')
  const [phone, setPhone] = useState('+7')
  const [code, setCode] = useState('')
  const [sentTo, setSentTo] = useState<string | null>(null)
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

  const askForCode = () =>
    run(async () => {
      const result = await requestCode(phone.trim())
      if (result.error) setError(result.error)
      else setSentTo(result.channel === 'telegram' ? copy.codeSentTelegram : copy.codeSentSms)
    })

  const book = () =>
    run(async () => {
      if (!token) {
        const confirmed = await graphql<ConfirmPhoneCodeMutation, ConfirmPhoneCodeMutationVariables>(
          CONFIRM_PHONE_CODE,
          { input: { phone: phone.trim(), code: code.trim() } },
        )
        const failure = confirmed.confirmPhoneVerification?.errors[0]?.code
        if (failure || !confirmed.confirmPhoneVerification?.verified) return setError(message(failure))
      }

      const data = await graphql<CreateRequestMutation, CreateRequestMutationVariables>(
        CREATE_REQUEST,
        {
          input: {
            dentistProfileId: params.dentistId,
            clinicId: params.clinicId,
            requestedAt: params.at,
            comment: comment.trim() || undefined,
            patientName: token ? undefined : name.trim(),
            patientPhone: token ? undefined : phone.trim(),
          },
        },
        token,
      )
      const result = data.createAppointmentRequest
      const failure = result?.errors[0]?.code
      if (failure || !result?.appointment) return setError(message(failure))

      if (result.token) await adopt(result.token)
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

  const needsCode = !token && sentTo === null

  return (
    <KeyboardAvoidingView style={styles.flex} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
      <ScrollView contentContainerStyle={styles.screen} keyboardShouldPersistTaps="handled">
        <Stack.Screen options={{ title: text.title }} />

        <View style={styles.summary}>
          <Text style={styles.when}>{formatWhen(params.at, locale)}</Text>
          <Text style={styles.body}>{params.dentistName}</Text>
          <Text style={styles.soft}>{params.clinicName}</Text>
        </View>

        <Field label={text.name}>
          <TextInput style={styles.input} value={name} onChangeText={setName} editable={!token} autoComplete="name" testID="book-name" />
        </Field>

        {!token ? (
          <Field label={copy.phone}>
            <TextInput
              style={[styles.input, sentTo !== null && styles.locked]}
              value={phone}
              onChangeText={setPhone}
              editable={sentTo === null}
              keyboardType="phone-pad"
              autoComplete="tel"
              testID="book-phone"
            />
          </Field>
        ) : null}

        {!token && sentTo !== null ? (
          <>
            <Text style={styles.sent}>{sentTo}</Text>
            <Field label={copy.code}>
              <TextInput
                style={styles.input}
                value={code}
                onChangeText={setCode}
                keyboardType="number-pad"
                autoComplete="sms-otp"
                textContentType="oneTimeCode"
                maxLength={6}
                autoFocus
                testID="book-code"
              />
            </Field>
          </>
        ) : null}

        <Field label={text.comment}>
          <TextInput
            style={[styles.input, styles.multiline]}
            value={comment}
            onChangeText={setComment}
            placeholder={text.commentPlaceholder}
            placeholderTextColor={colors.inkFaint}
            multiline
          />
        </Field>

        {error ? (
          <Text style={styles.error} accessibilityRole="alert">
            {error}
          </Text>
        ) : null}

        <Pressable
          style={({ pressed }) => [styles.primary, (pressed || busy) && styles.primaryPressed]}
          onPress={needsCode ? askForCode : book}
          disabled={busy || !name.trim()}
          accessibilityRole="button"
          testID="book-submit"
        >
          <Text style={styles.primaryText}>
            {busy ? (needsCode ? copy.sendingCode : text.sending) : needsCode ? copy.getCode : text.submit}
          </Text>
        </Pressable>
        <LegalNote />

        {!token ? (
          <Link href="/login" style={styles.link}>
            {copy.signInPrompt}
          </Link>
        ) : null}
      </ScrollView>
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
  locked: { backgroundColor: colors.sand, color: colors.inkSoft },
  sent: { marginBottom: space(2), fontSize: 14, color: colors.pineStrong },
  error: { marginBottom: space(3), fontSize: 14, color: colors.danger },
  primary: { height: 50, paddingHorizontal: space(8), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  primaryPressed: { backgroundColor: colors.pineStrong },
  primaryText: { color: '#fff', fontSize: 17, fontWeight: '600' },
  link: { marginTop: space(4), textAlign: 'center', fontSize: 15, color: colors.pine },
})
