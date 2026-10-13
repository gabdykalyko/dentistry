// A link to the site that the system handed to the app (universal links on
// iOS, app links on Android). The site puts Kazakh under /kk; the app has one
// set of screens and keeps the language in its own settings, so the prefix is
// dropped and /kk/dentist/<id> opens the same profile as /dentist/<id>. Any
// other address — the app's own scheme, Expo Go's — passes through untouched.
const SITE_KAZAKH = /^(https:\/\/dentistry\.kz)?\/kk(?=\/)/

export function redirectSystemPath({ path }: { path: string; initial: boolean }) {
  return path.replace(SITE_KAZAKH, '$1')
}
