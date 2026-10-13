import Constants from 'expo-constants'
import * as Device from 'expo-device'
import * as Notifications from 'expo-notifications'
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
export async function obtainPushToken(channelName: string): Promise<string | null> {
  if (!Device.isDevice) return null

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

export async function registerPushDevice(authToken: string, pushToken: string, locale: Locale) {
  await graphql<RegisterPushDeviceMutation, RegisterPushDeviceMutationVariables>(
    REGISTER_PUSH_DEVICE,
    { input: { token: pushToken, platform: Platform.OS === 'ios' ? 'ios' : 'android', locale } },
    authToken,
  )
}

export async function unregisterPushDevice(authToken: string, pushToken: string) {
  await graphql<UnregisterPushDeviceMutation, UnregisterPushDeviceMutationVariables>(
    UNREGISTER_PUSH_DEVICE,
    { input: { token: pushToken } },
    authToken,
  )
}
