import type { ReactNode } from 'react'
import { StyleSheet, View } from 'react-native'

import { colors } from '@/lib/theme'

// In a browser on a desktop the app keeps a phone-to-tablet width: a centred
// column on the paper ground, the tab bar under it, rather than lines of text
// and buttons stretched across 1280 px. On a phone it is simply full width.
export function Frame({ children }: { children: ReactNode }) {
  return (
    <View style={styles.page}>
      <View style={styles.column}>{children}</View>
    </View>
  )
}

const styles = StyleSheet.create({
  page: { flex: 1, backgroundColor: colors.sand },
  column: {
    flex: 1,
    width: '100%',
    maxWidth: 760,
    alignSelf: 'center',
    backgroundColor: colors.canvas,
    borderLeftWidth: 1,
    borderRightWidth: 1,
    borderColor: colors.line,
  },
})
