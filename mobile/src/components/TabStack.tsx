import { Stack } from 'expo-router'
import { Platform } from 'react-native'

import { tabHeaderOptions } from '@/lib/header-options'
import { colors } from '@/lib/theme'

// Native tabs have no header of their own: each tab is a stack of one screen.
// The screen's first scroll view needs contentInsetAdjustmentBehavior="automatic"
// for the title to collapse as it scrolls.
export function TabStack({ title }: { title: string }) {
  return <Stack screenOptions={tabHeaderOptions(Platform.OS, title, colors)} />
}
