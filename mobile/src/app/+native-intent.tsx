// A link to the site that the system handed to the app (universal links on
// iOS, app links on Android; the claimed paths are in AppLinksController).
// Two prefixes exist only on the web and are dropped here:
// - /kk: the site puts Kazakh under it; the app has one set of screens and
//   keeps the language in its own settings, so /kk/dentist/<id> opens the
//   same profile as /dentist/<id>;
// - /app: the app's own web build is served there (experiments.baseUrl), so
//   https://stomdoc.kz/app/request/<id> is the app's /request/<id>.
// The host is kept as given. Any other address — the app's own scheme, Expo
// Go's — passes through untouched.
const SITE_PREFIX = /^((?:https:\/\/[^/]+)?)\/(?:kk|app)(?=\/|$)/

export function redirectSystemPath({ path }: { path: string; initial: boolean }) {
  const rewritten = path.replace(SITE_PREFIX, '$1')
  return rewritten === '' || /^https:\/\/[^/]+$/.test(rewritten) ? `${rewritten}/` : rewritten
}
