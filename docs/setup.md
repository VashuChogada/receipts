# Setup details

The README has the quick version. This covers the rest.

## What runs where

- `receipts`: the image from the root `Dockerfile`. Its first stage builds
  the web app; the second is `python:3.12-slim` plus Tesseract, poppler and
  the Python packages. Docker reuses the apt and pip layers until
  `requirements.txt` changes, so rebuilding after a code change is quick. It
  listens on port 8491 and keeps everything in `/data`.
- `caddy` (the `https` profile in `compose.yaml`): `caddy:2-alpine` with
  `docker/Caddyfile`, at `https://<server>:8493`. It only answers devices on
  your home network.

The data folder (`./data` by default, `RECEIPTS_DATA` in `.env`):

```
data/
  receipts/   your scans and their .json files: back this up
  receipts.db search index, rebuilt from receipts/ if it's missing
  models/     the reading and search models
  cache/
caddy-data/   Caddy's own files, including the local CA
```

## Settings

Set them in `.env` (see `.env.example`), or with `-e` on `docker run`:

| Variable | Default | |
| --- | --- | --- |
| `TZ` | `UTC` | Time zone |
| `DATE_ORDER` | `MDY` | How to read 04/03: `MDY` or `DMY` |
| `CURRENCY` | `USD` | |
| `AUTO_FILE` | `on` | File receipts that read cleanly without review |
| `SEMANTIC_SEARCH` | `on` | Meaning-based search (downloads a 67 MB model once) |
| `SESSION_DAYS` | `90` | How long a login lasts |
| `APP_HOST` / `APP_PORT` | `0.0.0.0` / `8491` | Where the app listens inside the container |
| `FORWARDED_ALLOW_IPS` | `127.0.0.1` | Proxies whose `X-Forwarded-For` is trusted |

## Hosting it elsewhere

Anything that can build a Dockerfile and mount a volume at `/data` can run
it: build the root `Dockerfile`, publish port 8491, and set the settings
above as environment variables. For HTTPS, run `caddy:2-alpine` with
`docker/Caddyfile`, where it can reach the app on 127.0.0.1:8491.

## Problems

- **A receipt stays on "Reading", or the page shows a 502 error.** Check
  `docker compose logs receipts`. On the very first start it can take a few
  minutes before the app is up.
- **Search misses something.** Settings → Rebuild index.
- **Dates read the wrong way round (04/03 vs 03/04).** Set `DATE_ORDER`.

## Adding people

The first account you create is the admin. Add everyone else in Settings →
Household.

## Running it locally

On Windows you need Python 3.11+, Node 20+ and Tesseract
(`C:\Program Files\Tesseract-OCR`).

```bash
cd backend && python -m venv .venv && .venv/Scripts/pip install -r requirements-dev.txt
cd ../frontend && npm ci && npm run build
```

Then `scripts/dev-server.cmd` serves it on http://localhost:8491, with its
data in `backend/data-dev`. For working on the UI, `npm run dev` in
`frontend/` reloads as you edit.

On Linux or macOS:

```bash
cd backend && DATA_DIR=data-dev STATIC_DIR=../frontend/dist MODEL_CACHE=.models .venv/bin/python -m uvicorn app.main:app --port 8491
```

Tests: `python -m pytest` in `backend/`, `npm test` in `frontend/`.

## Optional: HTTPS for phones

You don't need this. Over plain HTTP everything works, and the scan button
opens your phone's camera app. HTTPS adds a live viewfinder inside the app and
lets you install it as a proper home-screen app. It also encrypts your
password on the Wi-Fi.

To turn it on:

1. Set `RECEIPTS_HOST` in `.env` to the server's IP address on your network,
   then `docker compose --profile https up -d`.
2. On each phone, open `https://<server>:8493/ca.crt` and install the
   certificate.
   - iPhone: Settings → General → VPN & Device Management → install the
     profile, then Settings → General → About → Certificate Trust Settings →
     turn on "Caddy Local Authority".
   - Android: Settings → Security → Encryption & credentials → Install a
     certificate → CA certificate.
3. Open `https://<server>:8493` from then on.

Keep `caddy-data/`: if it's lost, every phone has to install a new
certificate.
