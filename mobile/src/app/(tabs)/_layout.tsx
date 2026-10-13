import { Tabs } from 'expo-router'
import { type ColorValue, Text } from 'react-native'

import { useSession } from '@/lib/session'
import { colors } from '@/lib/theme'

// Search needs no account. The inbox exists only for dentists and clinic
// admins; everyone else never sees the tab.
const icon = (glyph: string) =>
  function TabIcon({ color }: { color: ColorValue }) {
    return <Text style={{ fontSize: 18, color }}>{glyph}</Text>
  }

export default function TabsLayout() {
  const { copy, isProfessional } = useSession()

  return (
    <Tabs
      screenOptions={{
        tabBarActiveTintColor: colors.pine,
        tabBarInactiveTintColor: colors.inkFaint,
        tabBarStyle: { backgroundColor: colors.canvas, borderTopColor: colors.line },
        headerStyle: { backgroundColor: colors.canvas },
        headerTintColor: colors.ink,
        headerShadowVisible: false,
        sceneStyle: { backgroundColor: colors.canvas },
      }}
    >
      <Tabs.Screen name="index" options={{ title: copy.tabs.search, tabBarIcon: icon('⌕'), tabBarButtonTestID: 'tab-search' }} />
      <Tabs.Screen name="visits" options={{ title: copy.tabs.visits, tabBarIcon: icon('◷'), tabBarButtonTestID: 'tab-visits' }} />
      <Tabs.Screen
        name="inbox"
        options={{ title: copy.tabs.inbox, tabBarIcon: icon('✉'), tabBarButtonTestID: 'tab-inbox', href: isProfessional ? undefined : null }}
      />
      <Tabs.Screen name="profile" options={{ title: copy.tabs.profile, tabBarIcon: icon('◉'), tabBarButtonTestID: 'tab-profile' }} />
    </Tabs>
  )
}
