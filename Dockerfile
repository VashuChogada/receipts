# The receipts app in one image: the web UI is built in the first stage, the
# Python backend with Tesseract and poppler runs in the second. Build it from
# the repo root:  docker build -t receipts .   (or docker compose up -d)
# Classic-builder compatible: no RUN --mount or heredocs.

FROM node:22-slim AS ui
WORKDIR /ui
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY frontend/ ./
RUN npm run build

FROM python:3.12-slim

# Tesseract and poppler read receipts; GLib is for OpenCV (the OCR model).
# Debian trixie renamed GLib libglib2.0-0t64; older releases call it libglib2.0-0.
RUN set -eu; \
    apt-get update -qq; \
    glib=libglib2.0-0; \
    if apt-cache show libglib2.0-0t64 >/dev/null 2>&1; then glib=libglib2.0-0t64; fi; \
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
      tesseract-ocr tesseract-ocr-eng poppler-utils curl "$glib" >/dev/null; \
    rm -rf /var/lib/apt/lists/*

# Its own layer, so a change that leaves requirements.txt alone reuses it.
COPY backend/requirements.txt /tmp/requirements.txt
RUN python -m venv /venv \
 && /venv/bin/pip install --no-cache-dir --disable-pip-version-check --progress-bar off -r /tmp/requirements.txt

COPY backend/app /app/app
COPY docker/start.sh /app/start.sh
COPY --from=ui /ui/dist /app/static
WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    STATIC_DIR=/app/static \
    DATA_DIR=/data \
    APP_HOST=0.0.0.0 \
    APP_PORT=8491
VOLUME /data
EXPOSE 8491
HEALTHCHECK --interval=1m --timeout=5s --start-period=5m \
  CMD curl -fsS "http://127.0.0.1:${APP_PORT}/api/health" >/dev/null || exit 1
CMD ["sh", "/app/start.sh"]
