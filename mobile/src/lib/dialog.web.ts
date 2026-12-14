// The browser's own dialogs: plain, but they exist on every phone and desktop,
// and react-native-web's Alert is a no-op.

export function notify(message: string) {
  window.alert(message)
}

export function ask(title: string, message: string | undefined, _labels: { keep: string; confirm: string }): Promise<boolean> {
  return Promise.resolve(window.confirm(message ? `${title}\n\n${message}` : title))
}
