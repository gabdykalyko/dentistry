import { QueryClientProvider } from '@tanstack/react-query'
import { Stack } from 'expo-router'
import { StatusBar } from 'expo-status-bar'

import { queryClient, useAppStateFocus } from '@/api/query'
import { Frame } from '@/components/Frame'
import { VersionGate } from '@/components/VersionGate'
import { useNotificationTaps } from '@/lib/notification-taps'
import { withSentry } from '@/lib/sentry'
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
          <Frame>
            <Stack
              screenOptions={{
                headerStyle: { backgroundColor: colors.canvas },
                headerTintColor: colors.ink,
                headerShadowVisible: false,
                contentStyle: { backgroundColor: colors.canvas },
              }}
            >
              <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
              <Stack.Screen name="login" options={{ presentation: 'modal', headerShown: false }} />
              <Stack.Screen name="book" options={{ presentation: 'modal' }} />
              <Stack.Screen name="report-review" options={{ presentation: 'modal' }} />
            </Stack>
          </Frame>
        </VersionGate>
      </SessionProvider>
    </QueryClientProvider>
  )
}

export default withSentry(RootLayout)
