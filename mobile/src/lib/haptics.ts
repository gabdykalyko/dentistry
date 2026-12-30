import * as Haptics from 'expo-haptics'

// A short buzz when the server accepted what was done: a booking, an answer to
// a request, a review, a case. Silent where the phone cannot.
export const succeeded = () => void Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success).catch(() => undefined)
