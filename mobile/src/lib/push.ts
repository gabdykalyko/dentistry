import { isRunningInExpoGo } from 'expo'
import Constants from 'expo-constants'
import * as Device from 'expo-device'
import * as Notifications from 'expo-notifications'
import * as SecureStore from 'expo-secure-store'
import { Platform } from 'react-native'

import { graphql } from '@/api/client'
import { REGISTER_PUSH_DEVICE, UNREGISTER_PUSH_DEVICE } from '@/api/documents'
import type {
  RegisterPushDeviceMutation,
  RegisterPushDeviceMutationVariables,
  UnregisterPushDeviceMutation,
  UnregisterPushDeviceMutationVariables,
} from '@/api/generated/types'
import type { Locale } from '@/lib/copy'

// The channel new requests arrive on (Android). Named in app.json too, as the
// default channel, and it has to exist before Android 13 asks for permission.
const CHANNEL = 'requests'

// Shown while the app is open as well: a new request is worth interrupting for.
Notifications.setNotificationHandler({
  handleNotification: async () => ({
    shouldShowBanner: true,
    shouldShowList: true,
    shouldPlaySound: true,
    shouldSetBadge: false,
  }),
})

// Asks for permission and returns this phone's Expo push token, or null when
// there is none to be had: a simulator, a refusal, no network, or Expo Go on
// Android, which stopped supporting push in SDK 53 and needs a development
// build. None of those may stop the app from working; they only mean no push.
async function obtainPushToken(channelName: string): Promise<string | null> {
  if (!Device.isDevice) return null
  // Expo Go on Android cannot receive push at all (getExpoPushTokenAsync
  // throws there): skip it rather than ask for a permission that buys nothing.
  if (isRunningInExpoGo() && Platform.OS === 'android') return null

  try {
    if (Platform.OS === 'android') {
      await Notifications.setNotificationChannelAsync(CHANNEL, {
        name: channelName,
        importance: Notifications.AndroidImportance.MAX,
      })
    }

    const existing = await Notifications.getPermissionsAsync()
    const status = existing.granted ? 'granted' : (await Notifications.requestPermissionsAsync()).status
    if (status !== 'granted') return null

    const projectId = Constants.expoConfig?.extra?.eas?.projectId ?? Constants.easConfig?.projectId
    const { data } = await Notifications.getExpoPushTokenAsync({ projectId })
    return data
  } catch {
    return null
  }
}

// The push token this phone registered, kept so sign-out can take it back.
const PUSH_TOKEN_KEY = 'dentistry.pushToken'

// Whenever someone is signed in, make sure this phone is registered for push.
// Repeated on every launch: it refreshes the token's owner and last-seen time,
// and picks up a permission granted later in the system settings. Push is a
// convenience; nothing fails without it.
export async function registerThisDevice(channelName: string, locale: Locale) {
  const pushToken = await obtainPushToken(channelName)
  if (!pushToken) return
  try {
    await graphql<RegisterPushDeviceMutation, RegisterPushDeviceMutationVariables>(REGISTER_PUSH_DEVICE, {
      input: { token: pushToken, platform: Platform.OS === 'ios' ? 'ios' : 'android', locale },
    })
    await SecureStore.setItemAsync(PUSH_TOKEN_KEY, pushToken)
  } catch {
    // The inbox works without push.
  }
}

// Before signing out: this phone stops receiving the account's requests.
export async function unregisterThisDevice() {
  const pushToken = await SecureStore.getItemAsync(PUSH_TOKEN_KEY).catch(() => null)
  if (pushToken) {
    await graphql<UnregisterPushDeviceMutation, UnregisterPushDeviceMutationVariables>(UNREGISTER_PUSH_DEVICE, {
      input: { token: pushToken },
    }).catch(() => undefined)
  }
  await SecureStore.deleteItemAsync(PUSH_TOKEN_KEY).catch(() => undefined)
}
