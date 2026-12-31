import { useId } from 'react'
import { InputAccessoryView, Keyboard, Platform, Pressable, StyleSheet, Text, TextInput, type TextInputProps, View } from 'react-native'

import { useSession } from '@/lib/session'
import { colors, space } from '@/lib/theme'

// The number and phone pads have no key that closes them, and a multiline
// field's «return» makes a new line: on iOS «Готово» sits above the keyboard.
//
// Each field has its own bar under its own id. React Native 0.88 reuses native
// inputs and, on a reused one, does not set an id equal to the one it had
// before (RCTTextInputComponentView), and a bar serves only the first field
// that carries its id. A shared constant id lost the button on both counts.
export function DoneInput(props: TextInputProps) {
  const id = useId()
  const { copy } = useSession()
  if (Platform.OS !== 'ios') return <TextInput {...props} />

  return (
    <>
      <TextInput {...props} inputAccessoryViewID={id} />
      <InputAccessoryView nativeID={id}>
        <View style={styles.bar}>
          <Pressable onPress={Keyboard.dismiss} accessibilityRole="button" hitSlop={8} testID="keyboard-done">
            <Text style={styles.done} maxFontSizeMultiplier={1.6}>
              {copy.done}
            </Text>
          </Pressable>
        </View>
      </InputAccessoryView>
    </>
  )
}

const styles = StyleSheet.create({
  bar: { flexDirection: 'row', justifyContent: 'flex-end', paddingHorizontal: space(4), paddingVertical: space(2.5), borderTopWidth: 1, borderTopColor: colors.line, backgroundColor: colors.canvas },
  done: { fontSize: 17, fontWeight: '600', color: colors.pine },
})
