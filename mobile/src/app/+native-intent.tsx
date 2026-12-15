// A link to the site that the system handed to the app (universal links on
// iOS, app links on Android; the claimed paths are in AppLinksController and
// app.json). It is rewritten to the app's own screen:
// - /kk is dropped: the site puts Kazakh under it; the app has one set of
//   screens and keeps the language in its own settings;
// - /app is dropped: the addresses of the old web build, removed under
//   ADR 0002 (https://stomdoc.kz/app/request/<id>), were the app's own paths,
//   and links to them are still out there;
// - a page of the site's cabinet becomes the screen that does the same
//   (/account/inbox/<id> is the request screen, /account is the profile tab).
// The host is kept as given. Any other address — the app's own scheme, Expo
// Go's — passes through untouched.
const SITE_PREFIX = /^((?:https:\/\/[^/]+)?)\/(?:kk|app)(?=\/|$)/
const ORIGIN = /^((?:https:\/\/[^/]+)?)(\/[^?#]*)?(.*)$/

// Site page => app screen. Checked in order, the first match wins.
const SITE_SCREENS: [RegExp, string][] = [
  [/^\/account\/inbox\/([\w-]+)$/, '/request/$1'],
  [/^\/account\/inbox$/, '/inbox'],
  [/^\/account\/doctor$/, '/doctor'],
  [/^\/account\/schedule$/, '/schedule'],
  [/^\/account\/clinics(\/.*)?$/, '/clinics$1'],
  [/^\/account\/cases\/new$/, '/cases/new'],
  [/^\/account$/, '/profile'],
]

export function redirectSystemPath({ path }: { path: string; initial: boolean }) {
  if (!/^(https:\/\/|\/)/.test(path)) return path
  const [, origin = '', page = '/', rest = ''] = path.replace(SITE_PREFIX, '$1').match(ORIGIN) ?? []
  const screen = SITE_SCREENS.reduce<string | null>(
    (found, [pattern, target]) => found ?? (pattern.test(page) ? page.replace(pattern, target) : null),
    null,
  )
  return `${origin}${screen ?? page}${rest}`
}
