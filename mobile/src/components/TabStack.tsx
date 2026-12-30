import { Stack } from 'expo-router'

import { colors } from '@/lib/theme'

// Native tabs have no header of their own: each tab is a stack of one screen,
// with the system's large title (iOS; Android keeps its ordinary bar). The
// screen's first scroll view needs contentInsetAdjustmentBehavior="automatic"
// for the title to collapse as it scrolls.
export function TabStack({ title }: { title: string }) {
  return (
    <Stack
      screenOptions={{
        title,
        headerLargeTitle: true,
        headerStyle: { backgroundColor: colors.canvas },
        headerLargeStyle: { backgroundColor: colors.canvas },
        headerTintColor: colors.ink,
        headerShadowVisible: false,
        headerLargeTitleShadowVisible: false,
        contentStyle: { backgroundColor: colors.canvas },
      }}
    />
  )
}
