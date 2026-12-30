import { KeyboardAvoidingView, Platform, ScrollView, type ScrollViewProps, StyleSheet } from 'react-native'

// A screen with fields: the keyboard must not cover the field being typed in,
// nor the button that sends. iOS insets the scroll view itself; elsewhere the
// screen is pushed up.
export function FormScroll(props: ScrollViewProps) {
  const scroll = (
    <ScrollView
      keyboardShouldPersistTaps="handled"
      contentInsetAdjustmentBehavior="automatic"
      automaticallyAdjustKeyboardInsets
      {...props}
    />
  )
  if (Platform.OS === 'ios') return scroll

  return (
    <KeyboardAvoidingView style={styles.flex} behavior="padding">
      {scroll}
    </KeyboardAvoidingView>
  )
}

const styles = StyleSheet.create({ flex: { flex: 1 } })
