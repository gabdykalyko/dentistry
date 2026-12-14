import * as Notifications from 'expo-notifications'
import { router } from 'expo-router'
import { useEffect } from 'react'

// A tap on a notification opens the request it is about. The last response
// covers a tap that launched the app from closed, before any listener existed.
// The web build has no push (notification-taps.web.ts).
export function useNotificationTaps() {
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
