import { Redirect, Stack } from 'expo-router'
import { useState } from 'react'
import { KeyboardAvoidingView, Platform, Pressable, StyleSheet, Text, TextInput, View } from 'react-native'

import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

export default function Login() {
  const { token, copy, signIn } = useSession()
  const [phone, setPhone] = useState('+7')
  const [password, setPassword] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)

  if (token) return <Redirect href="/inbox" />

  const submit = async () => {
    setBusy(true)
    setError(await signIn(phone.trim(), password))
    setBusy(false)
  }

  return (
    <KeyboardAvoidingView style={styles.screen} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
      <Stack.Screen options={{ headerShown: false }} />
      <Text style={styles.brand}>{copy.appName}</Text>
      <Text style={styles.heading}>{copy.signIn}</Text>

      <View style={styles.field}>
        <Text style={styles.label}>{copy.phone}</Text>
        <TextInput
          style={styles.input}
          value={phone}
          onChangeText={setPhone}
          keyboardType="phone-pad"
          autoComplete="tel"
          textContentType="telephoneNumber"
          accessibilityLabel={copy.phone}
        />
      </View>

      <View style={styles.field}>
        <Text style={styles.label}>{copy.password}</Text>
        <TextInput
          style={styles.input}
          value={password}
          onChangeText={setPassword}
          secureTextEntry
          autoComplete="current-password"
          textContentType="password"
          accessibilityLabel={copy.password}
        />
      </View>

      {error ? (
        <Text style={styles.error} accessibilityRole="alert">
          {error}
        </Text>
      ) : null}

      <Pressable
        style={({ pressed }) => [styles.button, (pressed || busy) && styles.buttonPressed]}
        onPress={submit}
        disabled={busy}
        accessibilityRole="button"
      >
        <Text style={styles.buttonText}>{busy ? copy.signingIn : copy.submit}</Text>
      </Pressable>
    </KeyboardAvoidingView>
  )
}

const styles = StyleSheet.create({
  screen: { flex: 1, justifyContent: 'center', padding: space(6), backgroundColor: colors.canvas },
  brand: { fontSize: 15, fontWeight: '600', color: colors.pine },
  heading: { marginTop: space(2), marginBottom: space(8), fontSize: 28, fontWeight: '600', color: colors.ink },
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
  error: { marginBottom: space(4), color: colors.danger, fontSize: 14 },
  button: { height: 48, alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  buttonPressed: { backgroundColor: colors.pineStrong },
  buttonText: { color: '#fff', fontSize: 17, fontWeight: '600' },
})
