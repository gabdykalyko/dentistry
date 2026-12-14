import { Stack, router, useLocalSearchParams } from 'expo-router'
import { useEffect, useState } from 'react'
import { Linking, Pressable, StyleSheet, Text, View } from 'react-native'

import { API_URL } from '@/api/client'
import { LegalNote } from '@/components/LegalNote'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

// Beta: Telegram is the only way in, for patients and professionals alike.
// The button opens the bot; this screen waits until the person confirms there
// (or cancels), and a first-timer gets an account.
export default function Login() {
  const { signedIn, copy, locale, signInWithTelegram, cancelTelegram } = useSession()
  const [waiting, setWaiting] = useState(false)
  const [error, setError] = useState<string | null>(null)

  // Where to go once signed in: the screen that sent the person here
  // (SignInFirst), only ever a path inside the app.
  const { next } = useLocalSearchParams<{ next?: string }>()
  const destination = next && next.startsWith('/') && !next.startsWith('//') ? next : null

  // Signed in: to that screen, else back to wherever sign-in was asked for,
  // or to the start.
  useEffect(() => {
    if (!signedIn) return
    if (destination) router.replace(destination as never)
    else if (router.canGoBack()) router.back()
    else router.replace('/')
  }, [signedIn, destination])

  // Leaving the screen stops the waiting.
  useEffect(() => cancelTelegram, [cancelTelegram])

  const start = async () => {
    setError(null)
    setWaiting(true)
    const outcome = await signInWithTelegram()
    setWaiting(false)
    if (outcome !== 'signedIn' && outcome !== 'cancelled') setError(copy.telegramOutcome[outcome] ?? copy.errors.generic)
  }

  const cancel = () => {
    cancelTelegram()
    setWaiting(false)
  }

  return (
    <View style={styles.screen}>
      <Stack.Screen options={{ headerShown: false }} />
      <Text style={styles.brand}>{copy.appName}</Text>
      <Text style={styles.heading}>{copy.signIn}</Text>
      <Text style={styles.lead}>{copy.signInLead}</Text>

      {waiting ? (
        <View style={styles.waiting} accessibilityLiveRegion="polite">
          <Text style={styles.waitingTitle}>{copy.telegramWaiting}</Text>
          <Text style={styles.waitingHint}>{copy.telegramHint}</Text>
          <Pressable onPress={cancel} accessibilityRole="button" style={styles.link} testID="login-cancel">
            <Text style={styles.linkText}>{copy.telegramCancel}</Text>
          </Pressable>
        </View>
      ) : (
        <Pressable
          style={({ pressed }) => [styles.button, pressed && styles.buttonPressed]}
          onPress={start}
          accessibilityRole="button"
          testID="login-telegram"
        >
          <Text style={styles.buttonText}>{copy.telegramButton}</Text>
        </Pressable>
      )}

      {error ? (
        <Text style={styles.error} accessibilityRole="alert">
          {error}
        </Text>
      ) : null}

      <View style={styles.legal}>
        <LegalNote />
      </View>
      <Pressable onPress={() => Linking.openURL(`${API_URL}${locale === 'kk' ? '/kk' : ''}/privacy`)} style={styles.link}>
        <Text style={styles.privacy}>{copy.privacy}</Text>
      </Pressable>
    </View>
  )
}

const styles = StyleSheet.create({
  screen: { flex: 1, justifyContent: 'center', padding: space(6), backgroundColor: colors.canvas },
  brand: { fontSize: 15, fontWeight: '600', color: colors.pine },
  heading: { marginTop: space(2), marginBottom: space(3), fontSize: 28, fontWeight: '600', color: colors.ink },
  lead: { marginBottom: space(6), fontSize: 15, lineHeight: 22, color: colors.inkSoft },
  waiting: { padding: space(4), borderRadius: radius.md, borderWidth: 1, borderColor: colors.line, backgroundColor: colors.pineTint },
  waitingTitle: { fontSize: 16, fontWeight: '600', color: colors.pineStrong },
  waitingHint: { marginTop: space(2), fontSize: 14, lineHeight: 20, color: colors.pineStrong },
  error: { marginTop: space(4), color: colors.danger, fontSize: 14 },
  button: { height: 48, alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  buttonPressed: { backgroundColor: colors.pineStrong },
  buttonText: { color: colors.onPine, fontSize: 17, fontWeight: '600' },
  legal: { marginTop: space(4) },
  link: { marginTop: space(4), alignItems: 'center' },
  linkText: { color: colors.pine, fontSize: 15 },
  privacy: { color: colors.inkFaint, fontSize: 13 },
})
