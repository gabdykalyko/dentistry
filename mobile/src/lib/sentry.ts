import * as Sentry from '@sentry/react-native'

// Crash and error reports, only when EXPO_PUBLIC_SENTRY_DSN is set: a
// development run or an Expo Go session sends nothing. No default PII — this
// app handles appointments with a dentist, and a crash report needs the stack,
// not who was holding the phone.
const dsn = process.env.EXPO_PUBLIC_SENTRY_DSN

if (dsn) {
  Sentry.init({
    dsn,
    sendDefaultPii: false,
    environment: __DEV__ ? 'development' : 'production',
  })
}

export const withSentry = <T,>(component: T): T => (dsn ? (Sentry.wrap(component as never) as T) : component)
