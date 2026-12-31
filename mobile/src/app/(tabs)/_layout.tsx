import { NativeTabs } from 'expo-router/native-tabs'
import { ActivityIndicator, StyleSheet } from 'react-native'

import { useSession } from '@/lib/session'
import { colors } from '@/lib/theme'

// The system's tab bar. Search needs no account. The inbox exists only for
// dentists and clinic admins; everyone else never sees the tab.
export default function TabsLayout() {
  const { copy, isProfessional, userLoading } = useSession()

  // Which tabs there are is settled before the bar is built: changing them
  // afterwards rebuilds it and loses the screen the person was on, and a link
  // to a tab that is not there yet goes nowhere.
  if (userLoading) return <ActivityIndicator color={colors.pine} style={styles.wait} />

  return (
    <NativeTabs tintColor={colors.pine} backgroundColor={colors.canvas}>
      <NativeTabs.Trigger name="(search)">
        <NativeTabs.Trigger.Label>{copy.tabs.search}</NativeTabs.Trigger.Label>
        <NativeTabs.Trigger.Icon sf="magnifyingglass" md="search" />
      </NativeTabs.Trigger>
      <NativeTabs.Trigger name="visits">
        <NativeTabs.Trigger.Label>{copy.tabs.visits}</NativeTabs.Trigger.Label>
        <NativeTabs.Trigger.Icon sf="calendar" md="calendar_today" />
      </NativeTabs.Trigger>
      <NativeTabs.Trigger name="inbox" hidden={!isProfessional}>
        <NativeTabs.Trigger.Label>{copy.tabs.inbox}</NativeTabs.Trigger.Label>
        <NativeTabs.Trigger.Icon sf="tray" md="inbox" />
      </NativeTabs.Trigger>
      <NativeTabs.Trigger name="profile">
        <NativeTabs.Trigger.Label>{copy.tabs.profile}</NativeTabs.Trigger.Label>
        <NativeTabs.Trigger.Icon sf={{ default: 'person.crop.circle', selected: 'person.crop.circle.fill' }} md="person" />
      </NativeTabs.Trigger>
    </NativeTabs>
  )
}

const styles = StyleSheet.create({ wait: { flex: 1, backgroundColor: colors.canvas } })
