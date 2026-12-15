import * as Sentry from '@sentry/react-native'

// Crash and error reports, only when EXPO_PUBLIC_SENTRY_DSN is set and not
// empty: a development run or an Expo Go session sends nothing. No default
// PII — this app handles appointments with a dentist, and a crash report needs
// the stack, not who was holding the phone.
const dsn = process.env.EXPO_PUBLIC_SENTRY_DSN

if (dsn) {
  Sentry.init({
    dsn,
    sendDefaultPii: false,
    environment: __DEV__ ? 'development' : 'production',
    // Belt and braces on top of sendDefaultPii: no user, no request bodies or
    // headers (the Bearer token, a patient's comment), and no console lines,
    // which could carry whatever a screen logged.
    beforeSend(event) {
      delete event.user
      if (event.request) {
        delete event.request.data
        delete event.request.headers
        delete event.request.cookies
      }
      return event
    },
    beforeBreadcrumb: (breadcrumb) => (breadcrumb.category === 'console' ? null : breadcrumb),
  })
}

export const withSentry = <T,>(component: T): T => (dsn ? (Sentry.wrap(component as never) as T) : component)
