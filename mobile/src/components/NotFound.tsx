import { Stack, router } from 'expo-router'
import { Pressable, StyleSheet, Text, View } from 'react-native'

import { useSession } from '@/lib/session'
import { colors, radius, space } from '@/lib/theme'

// A link the app cannot show: said in the app's languages, with a way home.
export function NotFound() {
  const { copy } = useSession()
  const text = copy.notFound

  return (
    <View style={styles.box}>
      <Stack.Screen options={{ title: text.title }} />
      <Text style={styles.text}>{text.body}</Text>
      <Pressable style={styles.button} onPress={() => router.replace('/')} accessibilityRole="button" testID="not-found-home">
        <Text style={styles.buttonText}>{text.home}</Text>
      </Pressable>
    </View>
  )
}

const styles = StyleSheet.create({
  box: { flex: 1, justifyContent: 'center', padding: space(8), gap: space(4) },
  text: { textAlign: 'center', fontSize: 15, lineHeight: 22, color: colors.inkSoft },
  button: { minHeight: 50, paddingVertical: space(2), alignItems: 'center', justifyContent: 'center', borderRadius: radius.md, backgroundColor: colors.pine },
  buttonText: { color: colors.onPine, fontSize: 17, fontWeight: '600' },
})
