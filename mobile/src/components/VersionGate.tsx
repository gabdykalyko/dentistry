import Constants from 'expo-constants'
import { useState, type ReactNode } from 'react'
import { Linking, Platform, Pressable, StyleSheet, Text, View } from 'react-native'

import { keys, useGraphQL } from '@/api/query'
import { APP_CONFIG } from '@/api/documents'
import type { AppConfigQuery } from '@/api/generated/types'
import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'
import { compareVersions } from '@/lib/version'

type Gate = 'ok' | 'soft' | 'block'

const installed = Constants.expoConfig?.version ?? '0.0.0'

// Asks the server which versions it still serves, on launch and whenever the
// app comes back to the foreground. Below the minimum it blocks and sends to
// the store; below the latest it suggests, once. If the check itself fails
// (no network, server down) the app carries on: a gate that locks people out
// on a bad connection is worse than an old version.
export function VersionGate({ children }: { children: ReactNode }) {
  const { copy } = useSession()
  const [dismissed, setDismissed] = useState(false)
  // Refetched when the app comes back to the foreground (useAppStateFocus);
  // a failed check keeps the last answer, or none.
  const config = useGraphQL<AppConfigQuery>(keys.appConfig, APP_CONFIG, undefined, { staleTime: 0 }).data?.appConfig
  const storeUrl = config ? (Platform.OS === 'ios' ? config.iosStoreUrl : config.androidStoreUrl) : null
  const gate: Gate = !config
    ? 'ok'
    : compareVersions(installed, config.minSupportedVersion) < 0
      ? 'block'
      : config.latestVersion && compareVersions(installed, config.latestVersion) < 0
        ? 'soft'
        : 'ok'

  const update = () => storeUrl && Linking.openURL(storeUrl)

  if (gate === 'block') {
    return (
      <View style={styles.block}>
        <Text style={styles.title}>{copy.update.blockTitle}</Text>
        <Text style={styles.body}>{copy.update.blockBody}</Text>
        {storeUrl ? (
          <Pressable style={styles.primary} onPress={update} accessibilityRole="button">
            <Text style={styles.primaryText}>{copy.update.button}</Text>
          </Pressable>
        ) : null}
      </View>
    )
  }

  return (
    <>
      {children}
      {gate === 'soft' && !dismissed ? (
        <View style={styles.banner}>
          <Text style={styles.bannerText}>{copy.update.soft}</Text>
          <View style={styles.bannerActions}>
            <Pressable onPress={() => setDismissed(true)} accessibilityRole="button" hitSlop={8}>
              <Text style={styles.later}>{copy.update.later}</Text>
            </Pressable>
            {storeUrl ? (
              <Pressable onPress={update} accessibilityRole="button" hitSlop={8}>
                <Text style={styles.now}>{copy.update.button}</Text>
              </Pressable>
            ) : null}
          </View>
        </View>
      ) : null}
    </>
  )
}

const styles = StyleSheet.create({
  block: { flex: 1, alignItems: 'center', justifyContent: 'center', padding: space(8), gap: space(4), backgroundColor: colors.canvas },
  title: { fontSize: 24, fontWeight: '600', color: colors.ink, textAlign: 'center' },
  body: { fontSize: 16, color: colors.inkSoft, textAlign: 'center', lineHeight: 23 },
  primary: { minHeight: 50, paddingVertical: space(2), paddingHorizontal: space(10), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  primaryText: { color: colors.onPine, fontSize: 17, fontWeight: '600' },
  banner: {
    position: 'absolute',
    left: space(4),
    right: space(4),
    bottom: space(24),
    padding: space(4),
    gap: space(2),
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius.lg,
    backgroundColor: colors.surface,
  },
  bannerText: { fontSize: 15, color: colors.ink },
  bannerActions: { flexDirection: 'row', justifyContent: 'flex-end', gap: space(5) },
  later: { fontSize: 15, color: colors.inkSoft },
  now: { fontSize: 15, color: colors.pine, fontWeight: '600' },
})
