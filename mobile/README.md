# Dentistry — mobile

The Expo app (SDK 58, expo-router). For now it is the professional side:
sign in as a dentist or clinic admin, see incoming requests, confirm, reject or
mark a visit done. Push notifications and the patient side come next; see
`docs/implementation_plan.md`, section 6.

## Run it on your phone

You need **Expo Go** from the App Store or Google Play. It must support SDK 58:
Expo Go's settings list the supported SDK. Expo ships the SDK 58 Expo Go to the
stores a few weeks after the SDK (released 2026-10-15), and the App Store has
lagged before; until then, use a development build.

1. Start the Rails API so the phone can reach it:

   ```bash
   bin/rails server -b 0.0.0.0 -p 3001
   ```

2. Start the app:

   ```bash
   cd mobile
   npm install
   npx expo start --go
   ```

   `--go` opens the project in Expo Go; without it Expo waits for a
   development build (see Push notifications below). Scan the QR code with the camera (iOS) or with Expo Go (Android). By
   default the app calls the API on the same machine Metro runs on, port 3001.

3. **On WSL2, or when the phone is on another network**, the phone cannot see
   your machine directly. Tunnel both:

   ```bash
   cloudflared tunnel --url http://localhost:3001     # prints https://<name>.trycloudflare.com
   EXPO_PUBLIC_API_URL=https://<name>.trycloudflare.com npx expo start --go --tunnel
   ```

   Development Rails already lets `*.trycloudflare.com` in.

   If Expo's own tunnel (ngrok) keeps failing with "failed to start tunnel",
   which happens after many restarts in a row, tunnel Metro through Cloudflare
   too and tell Expo the address:

   ```bash
   cloudflared tunnel --url http://localhost:8081    # https://<metro>.trycloudflare.com
   EXPO_PUBLIC_API_URL=https://<api>.trycloudflare.com \
   EXPO_PACKAGER_PROXY_URL=https://<metro>.trycloudflare.com npx expo start --go
   ```

   Then open `exps://<metro>.trycloudflare.com` in Expo Go (a QR code of that
   address works). Note the `exps://`: https, not `exp://`.

4. Sign in with Telegram: the server needs `TELEGRAM_BOT_TOKEN` and a public
   webhook (see the root README). To sign in as a clinic's dentist, add one in
   the panel (`/admin`, a clinic → «Добавить сотрудника») and open the invite.
   Expo Go asks you to be signed in to the same Expo account as the computer
   (`npx expo login` there, the profile tab in Expo Go).

## On the web, under /app

The same app is built for the browser and served by Rails at `/app` (no Node
server). From the repository root:

```bash
bin/build-app-web    # expo export --platform web, then installs it for Rails
bin/rails server     # open http://localhost:3000/app
```

The web build talks to the same origin with the site's cookie session, so it
needs no `EXPO_PUBLIC_API_URL`. What differs by platform sits in `*.web.ts`
and `*.web.tsx` files next to the native ones: sign-in start, credential, API
client, dialogs, the date input, push (none). A clinical case from the browser
opens the site's form (`/account/cases/new`). Rebuild after changing the app:
`/app` serves the last build, not the source.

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
npm run codegen      # after `npm run codegen` at the root, when the schema changed
npx expo-doctor
```

CI runs all three. Agent rules for this folder are in `AGENTS.md`.
