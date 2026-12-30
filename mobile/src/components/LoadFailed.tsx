import { Pressable, StyleSheet, Text, View } from 'react-native'

import { useSession } from '@/lib/session'
import { colors, space } from '@/lib/theme'

// The server did not answer: said as such, with a way to ask again. An empty
// list would read as «there is nothing».
export function LoadFailed({ onRetry }: { onRetry: () => void }) {
  const { copy } = useSession()

  return (
    <View style={styles.box} accessibilityLiveRegion="polite">
      <Text style={styles.text}>{copy.errors.network}</Text>
      <Pressable onPress={onRetry} accessibilityRole="button" hitSlop={12} testID="load-retry">
        <Text style={styles.retry}>{copy.retry}</Text>
      </Pressable>
    </View>
  )
}

const styles = StyleSheet.create({
  box: { alignItems: 'center', gap: space(3), padding: space(6), marginTop: space(6) },
  text: { textAlign: 'center', fontSize: 15, lineHeight: 22, color: colors.inkSoft },
  retry: { fontSize: 16, fontWeight: '500', color: colors.pine },
})
