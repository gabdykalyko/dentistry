import { QueryClientProvider } from '@tanstack/react-query'
import { Stack } from 'expo-router'
import { StatusBar } from 'expo-status-bar'

import { queryClient, useAppStateFocus } from '@/api/query'
import { VersionGate } from '@/components/VersionGate'
import { useNotificationTaps } from '@/lib/notification-taps'
import { withSentry } from '@/lib/sentry'
import { copyFor } from '@/lib/copy'
import { deviceLocale } from '@/lib/locale'
import { SessionProvider } from '@/lib/session'
import { colors } from '@/lib/theme'

function RootLayout() {
  useNotificationTaps()
  useAppStateFocus()

  return (
    <QueryClientProvider client={queryClient}>
      <SessionProvider>
        <StatusBar style="dark" />
        <VersionGate>
          <Stack
            screenOptions={{
              headerStyle: { backgroundColor: colors.canvas },
              headerTintColor: colors.ink,
              headerShadowVisible: false,
              contentStyle: { backgroundColor: colors.canvas },
            }}
          >
            {/* The title is what «назад» says: never the route group's name. */}
            <Stack.Screen name="(tabs)" options={{ headerShown: false, title: copyFor(deviceLocale()).back }} />
            <Stack.Screen name="login" options={{ presentation: 'modal', title: '' }} />
            <Stack.Screen name="book" options={{ presentation: 'modal' }} />
            <Stack.Screen name="report-review" options={{ presentation: 'modal' }} />
            <Stack.Screen name="report-case" options={{ presentation: 'modal' }} />
          </Stack>
        </VersionGate>
      </SessionProvider>
    </QueryClientProvider>
  )
}

export default withSentry(RootLayout)
