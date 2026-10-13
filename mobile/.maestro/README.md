# Maestro flows

End-to-end checks of the app on a simulator or a device, against a running
API with the development seeds (`bin/rails db:seed`). They select by `testID`,
never by text, so they pass in Russian and Kazakh alike.

```bash
# a development build or Expo Go with the app open, then:
maestro test .maestro/                       # every flow
maestro test .maestro/search.yaml            # one
maestro test -e DENTIST_ID=<uuid> .maestro/deep-link.yaml
```

- `search.yaml` — a patient opens the first dentist on the list and sees free
  times. Nothing is typed into search: Maestro cannot type Cyrillic on Android.
- `book.yaml` — picks a free time and gets as far as the one-time code. The
  code itself is not entered: it goes to a real phone.
- `professional-login.yaml` — the seeded dentist signs in with a password and
  sees the inbox. Signs out at the end so the other flows start as a guest.
- `deep-link.yaml` — `dentistry://dentist/<id>` opens the profile; a site link
  does the same once the domain's association files are live.

The flows target a development build (`kz.dentistry.app`,
`eas build --profile development`), not Expo Go: they launch the app by its id.
