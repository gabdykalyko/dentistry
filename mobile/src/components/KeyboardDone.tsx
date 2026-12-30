import { InputAccessoryView, Keyboard, Platform, Pressable, StyleSheet, Text, View } from 'react-native'

import { useSession } from '@/lib/session'
import { colors, space } from '@/lib/theme'

// The number and phone pads have no key that closes them, and a multiline
// field's «return» makes a new line: «Готово» sits above the keyboard. A field
// asks for it with inputAccessoryViewID={KEYBOARD_DONE}.
export const KEYBOARD_DONE = 'keyboard-done'

export function KeyboardDone() {
  const { copy } = useSession()
  if (Platform.OS !== 'ios') return null

  return (
    <InputAccessoryView nativeID={KEYBOARD_DONE}>
      <View style={styles.bar}>
        <Pressable onPress={Keyboard.dismiss} accessibilityRole="button" hitSlop={8} testID="keyboard-done">
          <Text style={styles.done} maxFontSizeMultiplier={1.6}>
            {copy.done}
          </Text>
        </Pressable>
      </View>
    </InputAccessoryView>
  )
}

const styles = StyleSheet.create({
  bar: { flexDirection: 'row', justifyContent: 'flex-end', paddingHorizontal: space(4), paddingVertical: space(2.5), borderTopWidth: 1, borderTopColor: colors.line, backgroundColor: colors.canvas },
  done: { fontSize: 17, fontWeight: '600', color: colors.pine },
})
