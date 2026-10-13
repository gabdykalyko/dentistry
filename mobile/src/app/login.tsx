import { Stack, router } from 'expo-router'
import { useEffect, useState } from 'react'
import { KeyboardAvoidingView, Linking, Platform, Pressable, StyleSheet, Text, TextInput, View } from 'react-native'

import { API_URL } from '@/api/client'

import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

type Mode = 'code' | 'password'

// A code by default: it works for everyone, and nobody has to remember a
// password. Dentists who sign in often can switch to theirs.
export default function Login() {
  const { token, copy, locale, signIn, requestCode, signInWithCode } = useSession()
  const [mode, setMode] = useState<Mode>('code')
  const [phone, setPhone] = useState('+7')
  const [password, setPassword] = useState('')
  const [code, setCode] = useState('')
  const [sentTo, setSentTo] = useState<string | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)

  // Signed in: back to wherever sign-in was asked for, or to the start.
  useEffect(() => {
    if (!token) return
    if (router.canGoBack()) router.back()
    else router.replace('/')
  }, [token])

  const run = async (action: () => Promise<void>) => {
    setBusy(true)
    setError(null)
    await action()
    setBusy(false)
  }

  const askForCode = () =>
    run(async () => {
      const result = await requestCode(phone.trim())
      if (result.error) setError(result.error)
      else setSentTo(result.channel === 'telegram' ? copy.codeSentTelegram : copy.codeSentSms)
    })

  const submit = () =>
    run(async () => {
      setError(mode === 'code' ? await signInWithCode(phone.trim(), code.trim()) : await signIn(phone.trim(), password))
    })

  const switchMode = (next: Mode) => {
    setMode(next)
    setError(null)
    setSentTo(null)
  }

  const waitingForCode = mode === 'code' && sentTo !== null

  return (
    <KeyboardAvoidingView style={styles.screen} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
      <Stack.Screen options={{ headerShown: false }} />
      <Text style={styles.brand}>{copy.appName}</Text>
      <Text style={styles.heading}>{copy.signIn}</Text>

      <View style={styles.modes} accessibilityRole="tablist">
        {(['code', 'password'] as const).map((value) => (
          <Pressable
            key={value}
            onPress={() => switchMode(value)}
            style={[styles.mode, mode === value && styles.modeActive]}
            accessibilityRole="tab"
            accessibilityState={{ selected: mode === value }}
            testID={`login-mode-${value}`}
          >
            <Text style={[styles.modeText, mode === value && styles.modeTextActive]}>
              {value === 'code' ? copy.byCode : copy.byPassword}
            </Text>
          </Pressable>
        ))}
      </View>

      <Field label={copy.phone}>
        <TextInput
          style={[styles.input, waitingForCode && styles.inputLocked]}
          value={phone}
          onChangeText={setPhone}
          editable={!waitingForCode}
          keyboardType="phone-pad"
          autoComplete="tel"
          textContentType="telephoneNumber"
          accessibilityLabel={copy.phone}
          testID="login-phone"
        />
      </Field>

      {mode === 'password' ? (
        <Field label={copy.password}>
          <TextInput
            style={styles.input}
            value={password}
            onChangeText={setPassword}
            secureTextEntry
            autoComplete="current-password"
            textContentType="password"
            accessibilityLabel={copy.password}
            testID="login-password"
          />
        </Field>
      ) : null}

      {waitingForCode ? (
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
              accessibilityLabel={copy.code}
              testID="login-code"
            />
          </Field>
        </>
      ) : null}

      {error ? (
        <Text style={styles.error} accessibilityRole="alert">
          {error}
        </Text>
      ) : null}

      <Pressable
        style={({ pressed }) => [styles.button, (pressed || busy) && styles.buttonPressed]}
        onPress={mode === 'code' && !waitingForCode ? askForCode : submit}
        disabled={busy}
        accessibilityRole="button"
        testID="login-submit"
      >
        <Text style={styles.buttonText}>
          {mode === 'code' && !waitingForCode
            ? busy
              ? copy.sendingCode
              : copy.getCode
            : busy
              ? copy.signingIn
              : copy.submit}
        </Text>
      </Pressable>

      {waitingForCode ? (
        <Pressable onPress={() => switchMode('code')} accessibilityRole="button" style={styles.link}>
          <Text style={styles.linkText}>{copy.changePhone}</Text>
        </Pressable>
      ) : null}

      <Pressable onPress={() => Linking.openURL(`${API_URL}${locale === 'kk' ? '/kk' : ''}/privacy`)} style={styles.link}>
        <Text style={styles.privacy}>{copy.privacy}</Text>
      </Pressable>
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
  screen: { flex: 1, justifyContent: 'center', padding: space(6), backgroundColor: colors.canvas },
  brand: { fontSize: 15, fontWeight: '600', color: colors.pine },
  heading: { marginTop: space(2), marginBottom: space(6), fontSize: 28, fontWeight: '600', color: colors.ink },
  modes: {
    flexDirection: 'row',
    marginBottom: space(5),
    padding: space(1),
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.md,
    backgroundColor: colors.sand,
  },
  mode: { flex: 1, alignItems: 'center', paddingVertical: space(2), borderRadius: radius.sm },
  modeActive: { backgroundColor: colors.surface },
  modeText: { fontSize: 15, color: colors.inkSoft },
  modeTextActive: { color: colors.ink, fontWeight: '600' },
  field: { marginBottom: space(4) },
  label: { marginBottom: space(1.5), fontSize: 14, color: colors.inkSoft },
  input: {
    height: 48,
    paddingHorizontal: space(4),
    borderWidth: 1,
    borderColor: colors.lineStrong,
    borderRadius: radius.md,
    backgroundColor: colors.surface,
    fontSize: 17,
    color: colors.ink,
  },
  inputLocked: { backgroundColor: colors.sand, color: colors.inkSoft },
  sent: { marginBottom: space(3), color: colors.pineStrong, fontSize: 14 },
  error: { marginBottom: space(4), color: colors.danger, fontSize: 14 },
  button: { height: 48, alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  buttonPressed: { backgroundColor: colors.pineStrong },
  buttonText: { color: '#fff', fontSize: 17, fontWeight: '600' },
  link: { marginTop: space(4), alignItems: 'center' },
  linkText: { color: colors.pine, fontSize: 15 },
  privacy: { color: colors.inkFaint, fontSize: 13 },
})
