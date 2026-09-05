# Retail Suite — Mobile

Single Flutter codebase targeting Android + iOS, talking to the existing
Retail Suite / Frappe REST APIs (`retail/retail/api/`).

## Architecture
```
lib/
  app/            # MaterialApp, router (go_router), theme
  core/
    api/          # ApiClient (dio), AuthService — HTTP layer
    config/       # AppConfig — base URL resolution
    storage/      # SecureStorage — session/token persistence
  features/
    auth/         # login screen + Riverpod auth state
```
State management: Riverpod. Navigation: go_router with an auth-aware
redirect. HTTP: dio, with the session cookie attached via interceptor
on native (see the CORS/Web note below for how this differs on Web).

## Status
Bootstrap only — see `../BACKLOG.md` for what's planned next
(Dashboard, Products, Purchases, Invoices, Reports, POS, Shifts — see
the reference screenshots noted in BACKLOG.md) and `../HANDOFF.md` for
the running session log.

## Base URL resolution — no manual config needed on Desktop
`AppConfig` tries two sources, in order:
1. **The bench's own `sites/common_site_config.json`** — this only
   works when the app runs as a Desktop process (Linux/macOS/Windows)
   on the *same machine* as the bench, since this project lives inside
   the bench's `apps/` folder. Nothing to set up for this case —
   `flutter run -d linux` just finds it.
2. **`.env`** (`RETAIL_SUITE_BASE_URL`) — the fallback, and the only
   option for Android, iOS, and Web, since those run on a different
   device/sandbox and can never read the bench's files directly.

## Running

### Linux Desktop (recommended for day-to-day dev — no CORS, no device needed)
```bash
sudo apt install clang cmake ninja-build g++ pkg-config libgtk-3-dev
cd mobile
flutter pub get
flutter run -d linux
```
The base URL is picked up automatically from the bench config — no
`.env` needed here.

### Android / iOS (the real target platforms)
```bash
cd mobile
cp .env.example .env
# edit .env: uncomment the ONE line matching how you're running the app
flutter pub get
flutter run
```
This environment can't reach pub.dev, so packages haven't been
fetched/verified here yet.

### Why the app can't just read `common_site_config.json` on mobile
The Flutter app runs on a phone, an emulator, or a browser tab — not
inside the bench process, and on a phone not even on the same
machine. There's no way for it to open a file on your dev PC's disk.
`.env` is the client-side equivalent of the one bench setting the app
actually needs (the base URL, derived from `webserver_port`).

Concretely, from the bench config Ahmed shared (`webserver_port: 8001`):
- Android emulator → `http://10.0.2.2:8001` (10.0.2.2 is the
  emulator's special alias for the host machine's localhost)
- Physical device on the same Wi-Fi → `http://192.168.8.5:8001`
- iOS simulator → `http://127.0.0.1:8001` (shares the host's localhost)

All three are in `.env.example` — uncomment the one that matches.

### Target platform matters: Android/iOS vs Chrome
If no Android emulator/iOS simulator is attached, `flutter run` falls
back to Chrome (Flutter Web) — a different networking model:

- **Android/iOS (real target):** no CORS, no browser cookie
  restrictions.
- **Chrome/Web (dev convenience only):** subject to the browser's Same
  Origin Policy, and `application/json` request bodies trigger a CORS
  **preflight** (OPTIONS) request on top of the actual request. Your
  bench's `common_site_config.json` currently has:
  ```
  "allow_cors": "http://192.168.8.5:5173"
  ```
  That's the Vite dev server for the existing `retail-suite` Vue app —
  it does **not** cover Flutter Web's dev port (e.g. 8080/34377), and
  Frappe would also need to actually handle the preflight OPTIONS
  request and return `Access-Control-Allow-Credentials: true`.

  Also: browsers never expose the `Set-Cookie` response header to JS,
  CORS or not — the app already accounts for this (see
  `AuthService`/`ApiClient`, guarded by `kIsWeb`) and relies on the
  browser's own cookie jar instead of reading the cookie manually.

Given all that, **Linux Desktop is the path of least resistance for
day-to-day development** on this machine (no CPU virtualization
support was found, so the Android Emulator can't run here at all —
see HANDOFF.md). Save Android/iOS/Web testing for when there's an
actual device available or a feature that needs it (camera-based
barcode scanning, for instance).

## Open decisions (see HANDOFF.md)
- Session-cookie auth (current) vs API key/secret per device.
- Repo layout: kept as `mobile/` inside this repo for now.
