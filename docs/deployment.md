# Deployment

The beta runs on stomdoc.hokage.dev (below); the public launch is still ahead.
This file records what the app needs to run somewhere real, and what is still
missing. What to do when something breaks is in
`docs/runbooks.md` (in Russian).

## The beta: stomdoc.hokage.dev

Since 2026-12-14, before there are real clinics or strangers, the app runs on
the developer's Hetzner server in Finland with Coolify (Docker Compose: web
with Solid Queue inside it, Postgres, a volume for uploads; memory limits 512 MB
and 256 MB, because the server's 3.7 GB is shared by every app on it). It stays out of search engines because
`SEO_INDEXING` is not set (see the table below), and the privacy policy says the data is in Finland for the beta. The
first real clinic, an ИП, or traffic from strangers moves it to the setup below
(docs/decisions.md, "Beta first").

## Demo data (the dev/demo server)

stomdoc.hokage.dev is the dev/demo environment: invented clinics and dentists;
the real product gets its own server. One variable, `DEMO_DATA=on`, says so:
every page (and `/admin`) carries a note that this is a test version with
invented doctors, the site stays closed to search engines whatever
`SEO_INDEXING` says, and two tasks are allowed to run. Without it they refuse,
and they also refuse when `SEO_INDEXING=on`. Never set it on the real product.

```bash
bin/rails demo:fill     # 12 clinics, 40 dentists, pictures, prices, hours, cases, reviews, bookings
bin/rails demo:remove   # takes out exactly that; real accounts and clinics stay
```

The portraits and clinic rooms are generated (FLUX.2 klein, run locally) and
show nobody who exists; clinic logos are drawn (`db/seeds/demo_data/images`).
The two before/after cases are real pairs from open-access articles, credited on
the pages (`Roster::CASES`, `images/cases`).

Three demo clinics («Бумажный тюльпан», «Лунный бобр», «Тёплый кактус») get full
working days in the calendar for the last working day and two weeks ahead;
repeat `demo:fill` when they run out. What a tester wrote into those clinics'
calendars as «занято» goes with each run.

`demo:fill` is safe to repeat: it creates only what is missing, brings demo
pictures up to date (a picture uploaded by hand is left alone), and moves demo
requests whose time has passed to new free times (free slots themselves come
from weekly schedules and never run out). Demo accounts have no Telegram, phone
or push device, so nothing is ever sent to them; a tester's own request to a
demo dentist reaches nobody and stays pending. `demo:remove` also deletes what
real people did with demo records (their requests to demo dentists, their
dentist's place in a demo clinic) and prints how many requests that was. The
procedure guide texts it fills (only into empty fields) and the list of
specialisations and services are reference data and stay.

On the server, after the change is deployed:

1. Back up first, on the server, and keep the file:
   `docker exec <db container> pg_dump -U dentistry -Fc dentistry > stomdoc-before-demo.dump`
   and check it lists tables: `docker exec -i <db container> pg_restore -l < stomdoc-before-demo.dump`.
2. In Coolify, the app's environment variables: add `DEMO_DATA` = `on`,
   leave `SEO_INDEXING` unset, and redeploy.
3. In Coolify's terminal for the web container: `bin/rails demo:fill`.
   A real person can be made an administrator of a demo clinic (an invitation,
   as any admin): `demo:fill` keeps the seat, `demo:remove` takes it out with
   the clinic and leaves the account.
4. Check: the note at the top of the site and under `/kk`, `/dentists/almaty`
   lists the demo dentists, `/robots.txt` disallows everything.

To undo: `bin/rails demo:remove` in the same terminal (with `DEMO_DATA` still
on), then delete the variable and redeploy. The dump is for anything worse
(docs/runbooks.md, «Восстановить базу из бэкапа»).

## Where it will run

Decided 2026-10-13. The reasons, and the hosts that were turned down, are in
`docs/implementation_plan.md` under "1. Deploy".

| Piece | Where |
| --- | --- |
| web (jobs run inside it) | one PS Cloud server in Kazakhstan, deployed with Coolify, shared with `duel` |
| Postgres | PS Cloud's managed PostgreSQL if it exists, otherwise in Coolify on the same server. A migration creates the `btree_gist` extension, so the database user needs `CREATE` on the database (the owner has it) |
| files | PS Cloud object storage (`ACTIVE_STORAGE_SERVICE=s3` plus `S3_ENDPOINT`) |
| backups | Hoster.kz, a second provider, so one outage cannot take both |
| domain | `stomdoc.kz`, registered at Hoster.kz; DNS stays there, pointing straight at the server |

Personal data has to stay in Kazakhstan, so nothing that holds it goes abroad:
not the database, not the backups, not patients' before/after photos. Sentry
is abroad; personal data in error reports still needs checking before launch.

## The image

`docker build -t dentistry .` builds a production image (checked 2026-10-14:
it builds, migrates an empty database, serves pages and assets). Node lives in the
build stage only, because `assets:precompile` invokes `vite:build` through
vite_rails; `node_modules` is removed after the bundle is built. The entrypoint
runs `db:prepare` before booting the server, so migrations apply on deploy.

The production image is built by GitHub Actions, not on the server: after a
green CI run on `main`, `.github/workflows/image.yml` pushes
`ghcr.io/gabdykalyko/dentistry:<sha>` and `:main` and calls the Coolify deploy
API. `docker-compose.yaml` names `:main` and has no `build:`, so Coolify only
pulls it. Rollback: Actions → Image → Run workflow with the `sha` of an earlier
commit (it points `:main` back at that image and deploys).

The Expo app (`mobile/`) is not in the image: it is built by EAS for iOS and
Android only (ADR 0002), and `.dockerignore` leaves the whole folder out.
`/app/*` redirects to the site's pages (`AppRedirectsController`). CI's
`image` job writes the image's size and build time into the run's summary.

## One process

| Process | Command | Notes |
| --- | --- | --- |
| web | `./bin/rails server` (the default) | Runs `db:prepare` first, so this is what migrates. With `SOLID_QUEUE_IN_PUMA` set (docker-compose sets it) Puma also runs Solid Queue, as threads of the same process (`solid_queue_mode :async` in `config/puma.rb`). |

Jobs are not optional: every Telegram message (a new request for the
clinic, the answer for the patient) goes out through `TelegramMessageJob`. Solid
Queue also runs the recurring
tasks in `config/recurring.yml`: a heartbeat every five minutes
(`WorkerHeartbeatJob`), a nightly delete of Telegram sign-in rows a day past
their expiry (`TelegramLoginCleanupJob`), and every fifteen minutes the reminder
the day before a confirmed visit (`AppointmentReminderJob`). Solid Queue runs on the
application's own database, so there is no second database to provision.

A separate worker container (`./bin/jobs`, same image, without
`SOLID_QUEUE_IN_PUMA` on web) is still possible if a job ever needs isolation,
say heavy image processing. It used to be one, and cost ~330 MB for a few texts
an hour. It does not migrate, so it crash-loops until web has migrated.

The image preloads jemalloc (`LD_PRELOAD`) and sets `MALLOC_ARENA_MAX=2`, which
keeps a threaded Ruby process from growing through fragmentation. Action Cable
(`/cable`) only tells open cabinet pages to refresh when an appointment
changes, on the in-process `async` adapter: no Redis. That holds while
everything runs in one process: jobs as threads inside Puma
(`solid_queue_mode :async`, checked locally: a job's refresh reaches the
browser, a forked worker's does not) and Puma not clustered. A separate worker
container, `solid_queue_mode :fork` or `WEB_CONCURRENCY` above 1 needs
`solid_cable` first, or broadcasts from the other processes reach nobody
(`spec/config/cable_spec.rb` fails when the repository's config moves to any
of them). A
change from a console or `bin/rails runner` refreshes nothing; pages show it on
their next load. The proxy in front must pass WebSocket upgrades on
`/cable`; without them the pages still work, they just do not refresh by
themselves.

The rate limits (`rate_limit` on `/graphql`: 300 requests a minute per
address, 20 sign-in starts per ten minutes; the report and suggestion forms)
count in `Rails.cache`, which is a `:memory_store` for the same reason: one
process sees every request, no table or Redis is needed, and a deploy only
resets the counters. A second process or container needs a shared store first
(`solid_cache` on the application database), or each one counts on its own and
every limit multiplies. The client address is `request.remote_ip`, which
trusts the proxy's `X-Forwarded-For` only from private addresses; a CDN in
front would need adding to `config.action_dispatch.trusted_proxies`.

## Environment variables

Required:

| Variable | Why |
| --- | --- |
| `SECRET_KEY_BASE` | `config/master.key` is not in the repository, so credentials cannot be decrypted. Rails reads this instead. |
| `DATABASE_URL` | Managed Postgres. |
| `APP_HOST` | The domain. Sets `config.hosts`; without it (and outside Render) production refuses to boot, rather than answer to any Host header. |
| `TELEGRAM_BOT_TOKEN` | The bot everyone signs in through (beta: the only way in), which also carries the notifications. The entrypoint points its webhook at `https://APP_HOST/telegram/webhook` on every boot. Without it nobody can sign in. |
| `TELEGRAM_CODE_REQUIRED` | Leave unset for now. `on` asks every sign-in for the code on the screen, the app's too; app builds older than the one that shows the code then cannot sign in (decisions.md, "number matching"). |
| `DEVISE_JWT_SECRET_KEY` | Signs API tokens. Falls back to `secret_key_base`, but a separate key means rotating one does not invalidate the other. |

Optional:

| Variable | Why |
| --- | --- |
| `EXPO_ACCESS_TOKEN` | Optional. Signs requests to Expo's Push Service; only needed if "enhanced push security" is switched on for the EAS project. |
| `DEMO_DATA` | `on` only on the dev/demo server: the test-version note on every page, no indexing, and `demo:fill` / `demo:remove` may run ("Demo data" above). |
| `PATIENT_ENTRY` | `on` lets clinics write in patients by hand, with a name and a phone. Only on a server in Kazakhstan. With `DEMO_DATA=on` it works for demo clinics alone, for showing it. Off by default: clinics can then only close time («Занято»). |
| `DEVELOPER_TELEGRAM_URL` | Optional. A `https://t.me/...` link for "Написать разработчику" in the footer and the journal; hidden when unset. |
| `LEGAL_ENTITY_NAME` | The operator of personal data, named in the terms, the consent and the privacy policy. Without it they say "владелец сервиса Dentistry". |
| `SUPPORT_WHATSAPP` | Optional. A WhatsApp number (`+7 701 123 45 67` in any spelling) for «Написать в WhatsApp» on «Врачам и клиникам»; hidden when unset or unreadable. |
| `SUPPORT_EMAIL` | Where the privacy policy tells people to write about their data. |
| `MOBILE_MIN_VERSION` | The oldest app version the API still serves (default `1.0.0`). Raise it only with a breaking API change: older apps then block and send to the store. |
| `MOBILE_LATEST_VERSION`, `MOBILE_IOS_STORE_URL`, `MOBILE_ANDROID_STORE_URL` | Optional. A newer version is suggested, not forced, and "Обновить" opens the store. |
| `APPLE_TEAM_ID`, `ANDROID_CERT_SHA256` | Optional. Turn on `/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json`, so a link to a page the app has a screen for (`AppLinksController::PATHS`: a dentist's profile, visits, the cabinet's inbox, doctor, schedule, clinics; and the old `/app/*` addresses) opens the installed app. The certificate is the Play App Signing SHA-256 from the Play Console (comma-separated if there are several). Without them both files 404 and links open the site. |
| `HEARTBEAT_URL` | Optional. A push-style check (healthchecks.io, Uptime Kuma's push monitor, Better Stack heartbeats) the job runner GETs every five minutes; the checker alarms when the pings stop. Jobs can be stuck while `/up` is green, and then no code goes out. Without it nothing is sent. |
| `SOURCE_COMMIT` | Build argument, not a runtime variable: the Image workflow passes the commit, the Dockerfile bakes it in, and Sentry uses it as the release. `SENTRY_RELEASE` overrides it. |
| `SENTRY_DSN` | Turns error tracking on. Without it the Sentry initializer returns immediately and the app makes no network calls, so this can be filled in after the first deploy. |
| `SEO_INDEXING` | `on` opens the site to search engines: pages lose `noindex`, `robots.txt` allows crawling (private paths excepted) and names the sitemap, and `/sitemap.xml` exists. Anything else, unset included, keeps the whole deployment closed: `robots.txt` disallows everything, every page says `noindex, nofollow`, the sitemap is a 404. Set it at the public launch on `stomdoc.kz`, never on the beta. (Replaces the old `NOINDEX`, which is now ignored and can be removed from Coolify.) |
| `SOLID_QUEUE_IN_PUMA` | Set by docker-compose: Puma runs Solid Queue inside itself. Unset, jobs need a separate `./bin/jobs`. |
| `JOB_CONCURRENCY` | Worker processes for a separate `./bin/jobs`, default 1. Ignored inside Puma. |

Once an S3-compatible bucket exists (uploads are lost on redeploy without it):

| Variable | Why |
| --- | --- |
| `ACTIVE_STORAGE_SERVICE=s3` | Switches storage off the container disk. |
| `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY` | Bucket credentials. |
| `S3_BUCKET`, `S3_REGION`, `S3_ENDPOINT` | Bucket location. R2 and B2 need the endpoint; AWS does not. |

## Still missing before a launch

- **Map tiles.** The map loads OpenStreetMap's own tiles, which their usage
  policy allows for light use only. Before real traffic, switch `TILES` in
  `app/javascript/widgets/ClinicMap.tsx` to a tile provider with a key and
  update the privacy policy's line about maps.

- **A legal entity.** There is none yet. Open an ИП (online, through eGov or
  Kaspi) before the first real clinic or patient: someone has to be the
  operator of personal data and sign with clinics. Set `LEGAL_ENTITY_NAME` to
  its name; every legal page names it.
- **A lawyer reads the package once** (`config/locales/*.yml`): `terms:`
  (`/terms`, with the section for dentists and clinics), `consent:`
  (`/consent`), `privacy:` (`/privacy`) and `case_consent:`
  (`/cases/consent-form`). Questions to put to them: is a line under the
  button enough consent or does it need a checkbox; data localisation; the
  medical advertising rules for before/after photos, prices and reviews; is
  the clinic licence line on its page enough. The privacy policy promises
  storage in Kazakhstan, which holds only once the PS Cloud deploy is done.
  After any change in substance, bump `Legal::VERSION`.
- **A Kazakh speaker reads the kk texts**, the legal ones above all.


- **Uptime monitoring.** Two checks, both outside the server so they still
  work when it is down: an HTTP check on `https://stomdoc.kz/up` (the web
  process) and a heartbeat at `HEARTBEAT_URL` (the jobs). Pick the service at
  deploy time; neither check sends any personal data.
- **Backups.** Whatever the host offers, restore one once. A backup that has
  never been restored is not a backup.
- **A Sentry account**, if error tracking is wanted from day one — the code is
  wired, only `SENTRY_DSN` is missing. The app has its own project: its DSN goes
  into the EAS build as `EXPO_PUBLIC_SENTRY_DSN`, and `SENTRY_ORG`,
  `SENTRY_PROJECT` and `SENTRY_AUTH_TOKEN` as EAS secrets so release builds
  upload source maps. Without them the app reports nothing and builds anyway.

## First admin

Seeds are for development only. On a fresh production database, sign in on the
site with Telegram once, then promote yourself:

```bash
bin/rails staff:make_admin TELEGRAM=your_username
```

Then open `/admin`. Clinic staff are added there ("Добавить сотрудника" on a
clinic), which answers with an invite link to send them.

## After it is up

- Check on the real domain: `/robots.txt` and `/sitemap.xml` name the right
  host, canonical URLs point at the domain, `?city_slug=` still 301s, HTTPS
  everywhere, `/admin` turns away non-staff.
- Submit the sitemap to Google Search Console and Yandex Webmaster.
