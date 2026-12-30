import { useEffect, useRef } from 'react'
import { Keyboard, KeyboardAvoidingView, Platform, ScrollView, type ScrollViewInstance, type ScrollViewProps, StyleSheet } from 'react-native'

import { KeyboardDone } from '@/components/KeyboardDone'

// A screen with fields: the keyboard must not cover the field being typed in,
// nor the button that sends. iOS insets the scroll view itself; elsewhere the
// screen is pushed up.
//
// `toEnd`: for a form whose only field is the last thing before its button.
// The system scrolls to show the caret and no more, which left a comment box
// and «Опубликовать» under the keyboard.
export function FormScroll({ toEnd, ...props }: ScrollViewProps & { toEnd?: boolean }) {
  const ref = useRef<ScrollViewInstance>(null)

  useEffect(() => {
    if (!toEnd) return
    const shown = Keyboard.addListener('keyboardDidShow', () => ref.current?.scrollToEnd({ animated: true }))
    return () => shown.remove()
  }, [toEnd])

  const scroll = (
    <ScrollView
      ref={ref}
      keyboardShouldPersistTaps="handled"
      keyboardDismissMode="on-drag"
      contentInsetAdjustmentBehavior="automatic"
      automaticallyAdjustKeyboardInsets
      {...props}
    />
  )
  if (Platform.OS === 'ios') {
    return (
      <>
        {scroll}
        <KeyboardDone />
      </>
    )
  }

  return (
    <KeyboardAvoidingView style={styles.flex} behavior="padding">
      {scroll}
    </KeyboardAvoidingView>
  )
}

const styles = StyleSheet.create({ flex: { flex: 1 } })
