import * as Notifications from 'expo-notifications'
import { Stack, router } from 'expo-router'
import { StatusBar } from 'expo-status-bar'
import { QueryClientProvider } from '@tanstack/react-query'
import { useEffect } from 'react'

import { queryClient, useAppStateFocus } from '@/api/query'

import { VersionGate } from '@/components/VersionGate'
import { withSentry } from '@/lib/sentry'
import { SessionProvider } from '@/lib/session'
import { colors } from '@/lib/theme'

// A tap on a notification opens the request it is about. The last response
// covers a tap that launched the app from closed, before any listener existed.
function useNotificationTaps() {
  useEffect(() => {
    const open = (response: Notifications.NotificationResponse | null) => {
      const url = response?.notification.request.content.data?.url
      if (typeof url === 'string' && url.startsWith('/request/')) router.push(url as `/request/${string}`)
    }

    open(Notifications.getLastNotificationResponse())
    const subscription = Notifications.addNotificationResponseReceivedListener(open)
    return () => subscription.remove()
  }, [])
}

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
            <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
            <Stack.Screen name="login" options={{ presentation: 'modal', headerShown: false }} />
            <Stack.Screen name="book" options={{ presentation: 'modal' }} />
          </Stack>
        </VersionGate>
      </SessionProvider>
    </QueryClientProvider>
  )
}

export default withSentry(RootLayout)
