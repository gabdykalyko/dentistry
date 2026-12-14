import { Alert } from 'react-native'

// The system's dialogs. The web build has dialog.web.ts: react-native-web's
// Alert does nothing in a browser.

export function notify(message: string) {
  Alert.alert(message)
}

// Answers true when the person chose `confirm`.
export function ask(title: string, message: string | undefined, labels: { keep: string; confirm: string }): Promise<boolean> {
  return new Promise((resolve) =>
    Alert.alert(title, message, [
      { text: labels.keep, style: 'cancel', onPress: () => resolve(false) },
      { text: labels.confirm, style: 'destructive', onPress: () => resolve(true) },
    ]),
  )
}
