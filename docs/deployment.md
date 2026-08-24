# Deployment

Nothing is deployed yet. This file records what the app needs to run somewhere
real, and what is still missing.

## The image

`docker build -t dentistry .` builds a production image. Node lives in the
build stage only, because `assets:precompile` invokes `vite:build` through
vite_rails; `node_modules` is removed after the bundle is built. The entrypoint
runs `db:prepare` before booting the server, so migrations apply on deploy.

## Environment variables

Required:

| Variable | Why |
| --- | --- |
| `SECRET_KEY_BASE` | `config/master.key` is not in the repository, so credentials cannot be decrypted. Rails reads this instead. |
| `DATABASE_URL` | Managed Postgres. |
| `APP_HOST` | The domain. Sets `config.hosts` and the host used in mail links. Without it the app serves any Host header and mail links are broken. |
| `DEVISE_JWT_SECRET_KEY` | Signs API tokens. Falls back to `secret_key_base`, but a separate key means rotating one does not invalidate the other. |

Once an S3-compatible bucket exists (uploads are lost on redeploy without it):

| Variable | Why |
| --- | --- |
| `ACTIVE_STORAGE_SERVICE=s3` | Switches storage off the container disk. |
| `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY` | Bucket credentials. |
| `S3_BUCKET`, `S3_REGION`, `S3_ENDPOINT` | Bucket location. R2 and B2 need the endpoint; AWS does not. |

## Still missing before a launch

- **SMS provider.** `Auth::Services::SmsDeliverer` raises in production on
  purpose, so guest booking cannot work until a provider is wired in. It should
  also move into a background job at that point: right now the send happens
  inside the mutation, so a slow provider slows down every booking. There are
  no jobs in the app yet.
- **Password reset.** Devise's `:recoverable` is enabled but no delivery method
  is configured, so "forgot password" fails. Email is optional in this product —
  people sign in with a phone — so the honest fix is a reset by SMS code rather
  than an email provider. Decide before launch; today the flow is broken either
  way.
- **Error tracking and uptime monitoring.** Neither exists.
- **Backups.** Whatever the host offers, restore one once. A backup that has
  never been restored is not a backup.

## First admin

Seeds are for development only. On a fresh production database:

```bash
rake staff:create_admin PHONE=+77001234567 EMAIL=you@example.com PASSWORD=... FIRST_NAME=...
```

Then sign in and open `/admin`.

## After it is up

- Check on the real domain: `/robots.txt` and `/sitemap.xml` name the right
  host, canonical URLs point at the domain, `?city_slug=` still 301s, HTTPS
  everywhere, `/admin` turns away non-staff.
- Submit the sitemap to Google Search Console and Yandex Webmaster.
