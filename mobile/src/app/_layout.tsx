import { Stack } from 'expo-router'
import { StatusBar } from 'expo-status-bar'

import { SessionProvider } from '@/lib/session'
import { colors } from '@/lib/theme'

export default function RootLayout() {
  return (
    <SessionProvider>
      <StatusBar style="dark" />
      <Stack
        screenOptions={{
          headerStyle: { backgroundColor: colors.canvas },
          headerTintColor: colors.ink,
          headerShadowVisible: false,
          contentStyle: { backgroundColor: colors.canvas },
        }}
      />
    </SessionProvider>
  )
}
