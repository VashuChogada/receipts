# Receipts

I wanted somewhere to keep receipts I might need later, mostly HSA claims,
donations and warranties, and be able to pull up a whole year of them at tax
time. So this is a small app that runs on a home server. You take a photo of a
receipt with your phone, it reads the date, store and total, and files the
picture in a folder by year and month:

```
receipts/2026/03/Groceries/2026-03-14_Walmart_22.70_<id>.jpg
receipts/2026/03/Groceries/2026-03-14_Walmart_22.70_<id>.json
```

The reading happens on your server. Nothing is sent anywhere else.

<p>
  <img src="docs/screenshots/home.jpg" alt="Home: this year's total, HSA, donations and warranties" width="230">
  <img src="docs/screenshots/scan.jpg" alt="Scanning a receipt and tagging it HSA" width="230">
  <img src="docs/screenshots/receipts.jpg" alt="Receipts grouped by month, filtered by year or tag" width="230">
  <img src="docs/screenshots/reports.jpg" alt="Reports: download a year's HSA receipts or donations" width="230">
</p>

## What you can do with it

- Scan a receipt from your phone, or upload photos and PDFs. Tap HSA,
  Donation or Warranty while scanning to tag it.
- Most receipts file themselves. If the date or total can't be read, it shows
  up on the home screen so you can fill it in.
- Find receipts by year or tag, or search in plain words like "costco last
  month" or "hsa 2025".
- At tax time, download a year's HSA receipts or donations as a ZIP with a
  spreadsheet and every original.
- Share it with your household: everyone gets their own login.

## Setup

It runs anywhere Docker does: a NAS, a Raspberry Pi 4/5, an old PC.

```bash
git clone https://github.com/VashuChogada/receipts && cd receipts
cp .env.example .env        # your server's IP, time zone, date order, currency
docker compose up -d
```

Open `http://<your-server>:8491` and create the first account. The first start
takes a few minutes while it downloads its search model; watch it with
`docker compose logs -f`. To update: `git pull && docker compose up -d --build`.

For a live camera viewfinder and installing it as a phone app, turn on HTTPS
with `docker compose --profile https up -d` and open `https://<your-server>:8493`
([docs/setup.md](docs/setup.md#optional-https-for-phones)).

Without compose, the image is just the repo's `Dockerfile`:

```bash
docker build -t receipts .
docker run -d -p 8491:8491 -v "$PWD/data:/data" -e TZ=America/Chicago receipts
```

## Backups

Everything that matters is in `data/receipts/`: the pictures and a `.json`
file next to each one. Copy that folder somewhere now and then. If the
database is ever lost, the app rebuilds it from those files.

## How it works

It's a Python (FastAPI) backend with SQLite, and a Preact web app you can add
to your phone's home screen. Receipts are read with PP-OCRv6, a small text
recognition model, with Tesseract as a fallback. Search uses a small
embedding model (bge-small) so "coffee" also finds a Starbucks receipt. Both
models load only when needed and unload after a few minutes, so the app idles
at about 60 MB of memory.

It's one image (`python:3.12-slim` with Tesseract and the Python packages,
and the web app built in), plus the standard `caddy:2-alpine` for optional
HTTPS.
It's meant for your home network only, and turns away requests from the
internet.

More detail in [docs/architecture.md](docs/architecture.md). To run it on your
own computer while working on it, see
[docs/setup.md](docs/setup.md#running-it-locally).

## License

MIT
