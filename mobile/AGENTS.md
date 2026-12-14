# Dentistry — the Expo app

The app for dentists and clinic admins (the professional side first, patients
later), for the dentist marketplace in this repository. Product rules,
invariants and the reasons behind them are in the root `CLAUDE.md` and
`docs/decisions.md`. They apply here too. The server owns every rule; this app
displays what the GraphQL API answers and never re-implements a check.

## Verification

- `npx tsc --noEmit`, `npm run codegen` with no diff, and `npx expo-doctor`
  must pass. CI runs all three.
- **A UI change is run on a simulator or a device, and the answer says which
  platform was checked and which was not.** Bundling (`npx expo export`)
  proves the code compiles, not that a screen works.

## How it talks to the API

- One `POST /graphql` with `Authorization: Bearer <token>`. The token comes
  from the Telegram sign-in (`startTelegramLogin`, then `pollTelegramLogin`)
  and lives in `expo-secure-store`, never AsyncStorage (`src/lib/credential.ts`).
  The API client (`src/api/client.ts`) holds it; screens never pass it around
  and ask `useSession().signedIn` instead.
- The web build (`/app`, see README) has no token: `src/api/client.web.ts`
  sends the Rails cookie and `X-CSRF-Token`, `src/lib/credential.web.ts`
  keeps nothing. A platform difference goes into a `*.web.ts(x)` file next to
  the native one, with the same exports, never `Platform.OS` checks spread
  through screens. Alerts go through `src/lib/dialog.ts` (`Alert` does nothing
  on the web).
- Server data only through TanStack Query (`src/api/query.ts`): `useGraphQL`
  for a query under a key from `keys`, `useGraphQLMutation` with the keys it
  makes stale. No server data in `useState`; no Redux or RTK Query here.
  `UNAUTHENTICATED` anywhere drops the session once (`handleUnauthenticated`).
- Documents live in `src/api/documents.ts`; their types are generated into
  `src/api/generated/types.ts` from `../app/graphql/schema.graphql`. After a
  schema change: `npm run codegen` at the root first, then here.
- Branch on error codes (`UNAUTHENTICATED`, typed mutation errors), never on
  message text.
- Colours come from `src/lib/theme.ts`, which re-exports `src/lib/tokens.ts`,
  generated from `design/tokens.json` at the root (`node
  scripts/build-tokens.mjs`). No colour literal in a screen; CI fails on one.

## Expo (from the template)

This is an Expo/React Native mobile application. Prioritize mobile-first patterns, performance, and cross-platform compatibility.

## Expo has changed — do not trust your training data

Expo ships breaking changes every SDK release. APIs you remember are likely renamed, moved, or removed. Before writing any code that touches an Expo, EAS, or React Native API:

1. Read the major version of the `expo` package in `package.json`.
2. Fetch the matching versioned docs: `https://docs.expo.dev/versions/v<major>.0.0/`
3. For anything else, fetch https://docs.expo.dev/llms.txt — an index of all Expo docs with corrections to common LLM misconceptions. Follow its links to the specific page you need; never answer from memory.

## Commands

Use `bunx` instead of `npx` if the project uses bun (`bun.lock` present).

```bash
npx expo install <package>  # ALWAYS use instead of npm/yarn/pnpm/bun add — resolves SDK-compatible versions
npx expo start              # start the dev server
npx expo lint               # lint
npx tsc --noEmit            # typecheck
npx expo-doctor             # diagnose dependency and config issues
npx expo install --fix      # fix incompatible package versions
```

Run lint and typecheck before declaring any task done.

## Navigation & Routing

- Use **Expo Router** for all navigation. Routes live in `src/app/` — every file there is a screen, `_layout.tsx` files define navigators. Keep non-route code (components, hooks, utils) outside `src/app/`.
- Import `Link`, `router`, and `useLocalSearchParams` from `expo-router`.
- Docs: https://docs.expo.dev/router/introduction.md

## Building with EAS

Use EAS to build, sign, and submit the app in the cloud (`eas build`, `eas submit`) and to ship over-the-air updates (`eas update`) — no local Xcode or Android Studio required. Run EAS CLI as `bunx eas-cli <command>` in Bun projects, or `npx eas-cli@latest <command>` otherwise; substitute that for bare `eas` in docs examples.
Docs: https://docs.expo.dev/eas/index.md

## Rules

- If `ios/` and `android/` directories do not exist, they are generated (Continuous Native Generation). Never create or edit them by hand — configure native behavior in `app.json` and config plugins.
- Expo Go only includes its bundled native modules. After adding a library with native code, the app needs a development build: `npx expo run:ios|android` locally, or `eas build --profile development`.
- Prefer recommended Expo modules over third-party libraries, and check your available skills before adding dependencies. Docs: https://docs.expo.dev/versions/latest/index.md
