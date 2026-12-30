# Dentistry — mobile

The Expo app (SDK 58, expo-router) for iOS and Android. Patients search by
city, problem or procedure, open a dentist's or a clinic's page, book a free
time, follow their visits and leave a review; dentists and clinic admins
answer requests and keep their profile, schedule, clinics and cases. What is
on which side is in `docs/surfaces.md`.

## Run it on your phone

You need **Expo Go** from the App Store or Google Play, for SDK 58 (Expo Go's
settings list the SDK it supports; the store version runs one SDK at a time).
No Apple or Google developer account is needed for this.

By default the app talks to the beta, **https://stomdoc.hokage.dev**, so
nothing else has to run on your computer:

```bash
cd mobile
npm install
npx expo start --go --tunnel
```

Scan the QR code with the camera (iOS) or from Expo Go (Android). `--tunnel`
makes it work whatever network the phone is on (WSL2 included); `--go` opens
the project in Expo Go rather than waiting for a development build.

The beta only knows the API of what is deployed there, which is `main`. A
branch that adds to the API needs its own server: run Rails and point the app
at it.

```bash
bin/rails server -b 0.0.0.0 -p 3001                 # at the repository root
cloudflared tunnel --url http://localhost:3001      # https://<name>.trycloudflare.com
EXPO_PUBLIC_API_URL=https://<name>.trycloudflare.com npx expo start --go --tunnel
```

On the same Wi-Fi as the computer, `EXPO_PUBLIC_API_URL=local` uses the
computer's address on port 3001 without a tunnel. Development Rails already
lets `*.trycloudflare.com` in.

If Expo's own tunnel (ngrok) keeps failing with "failed to start tunnel",
which happens after many restarts in a row, tunnel Metro through Cloudflare
too and tell Expo the address:

```bash
cloudflared tunnel --url http://localhost:8081    # https://<metro>.trycloudflare.com
EXPO_PACKAGER_PROXY_URL=https://<metro>.trycloudflare.com npx expo start --go
```

Then open `exps://<metro>.trycloudflare.com` in Expo Go (a QR code of that
address works). Note the `exps://`: https, not `exp://`.

What Expo Go cannot do, and what the app does instead:

- **Push on Android**: Expo Go dropped it in SDK 53. The app skips push there
  and everything else works; requests still reach a dentist in Telegram.
- **Sentry**: off unless `EXPO_PUBLIC_SENTRY_DSN` is set, so an Expo Go session
  reports nothing.

Sign in with Telegram as on the site. To sign in as a clinic's dentist, add one
in the panel (`/admin`, a clinic → «Добавить сотрудника») and open the invite.

## Platforms

iOS and Android only (`platforms` in `app.json`). The website, the cabinet
included, is the Rails site (ADR 0002); old `/app/*` links redirect there in
a browser and still open the app on a phone (`+native-intent.tsx`).

## Push notifications

A new request is pushed to the dentist's and the clinic admins' phones. The
server side is in place (`PushDevice`, `PushNotificationJob`,
`Auth::Services::PushSender` via Expo's Push Service). Seeing one on a phone
needs more than Expo Go:

- **Android**: Expo Go dropped push in SDK 53. Make a development build,
  `npx eas-cli@latest build --profile development --platform android`, and
  give EAS the FCM v1 credentials of a Firebase project, which is free. Install
  the build, then `npx expo start --tunnel` (without `--go`).
- **iOS**: APNs keys need a paid Apple Developer account ($99 a year), and the
  device registered with `eas device:create` before the development build.

The app asks for permission after sign-in, registers the token, and drops it
on sign-out. Where push is unavailable it carries on without it.

## Checks

```bash
npx tsc --noEmit
npm test            # plain functions: plurals, sign-in, formats (test/)
npm run codegen      # after `npm run codegen` at the root, when the schema changed
npx expo-doctor
```

CI runs all three. Agent rules for this folder are in `AGENTS.md`.
