// AIO Myanmar Calendar — offline service worker.
//
// Why this file exists: Flutter 3.50/3.51 ships a service worker
// (flutter_service_worker.js) that UNREGISTERS ITSELF on activation —
// "Flutter's service worker is deprecated and will be removed in a
// future Flutter release." So the default web build has NO offline
// support. This worker provides it instead: it precaches the app shell
// and serves cache-first, so the PWA loads offline after the first visit.
//
// CACHE_VERSION is replaced at deploy time by .github/workflows/pages.yml
// with the commit SHA, so every deploy installs a fresh cache and the
// browser never serves a stale app shell.
const CACHE_VERSION = 'v1.5.0-2ec0c16';
const CACHE_NAME = 'aio-calendar-' + CACHE_VERSION;

// App-shell files precached on install. Paths are relative to the service
// worker's own location (the PWA is served under /app/ on
// calendar.aiohubpsm.app, so these resolve under /app/).
const CORE = [
  './',
  'index.html',
  'flutter_bootstrap.js',
  'flutter.js',
  'flutter_service_worker.js', // Flutter's own stub SW: cache it so its
  // registration does not 404 while offline (it unregisters itself anyway).
  'main.dart.js',
  'manifest.json',
  'favicon.png',
  'icons/Icon-192.png',
  'icons/Icon-512.png',
  'icons/Icon-maskable-192.png',
  'icons/Icon-maskable-512.png',
  'canvaskit/canvaskit.js',
  'canvaskit/canvaskit.wasm',
  'canvaskit/chromium/canvaskit.js',
  'canvaskit/chromium/canvaskit.wasm',
  'canvaskit/skwasm.js',
  'canvaskit/skwasm.wasm',
  'assets/FontManifest.json',
  'assets/AssetManifest.bin.json',
  'assets/fonts/MaterialIcons-Regular.otf',
  'assets/shaders/ink_sparkle.frag',
  'assets/shaders/stretch_effect.frag',
  'assets/assets/fonts/Padauk-Regular.ttf',
  'assets/assets/fonts/Padauk-Bold.ttf',
  'assets/assets/fonts/Pyidaungsu-Regular.ttf',
  'assets/assets/fonts/Pyidaungsu-Bold.ttf',
  'assets/assets/fonts/NotoSansMyanmar-Regular.ttf',
  'assets/assets/fonts/NotoSansMyanmar-Bold.ttf',
  'assets/assets/fonts/Zawgyi.ttf',
  'assets/assets/fonts/MyanmarFlower.ttf',
  'assets/assets/fonts/MyanmarJasmine.ttf',
  'assets/assets/fonts/MyanmarSagar.ttf',
  'assets/assets/icon/icon-1024.png',
  'assets/assets/promos.json',
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => cache.addAll(CORE)).then(() => self.skipWaiting()),
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) =>
        Promise.all(keys.filter((k) => k !== CACHE_NAME).map((k) => caches.delete(k))),
      )
      .then(() => self.clients.claim()),
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return; // only same-origin

  // Navigations: network first (so a new deploy is picked up when online),
  // falling back to the cached app shell when offline.
  if (req.mode === 'navigate') {
    event.respondWith(
      fetch(req)
        .then((res) => {
          const copy = res.clone();
          caches.open(CACHE_NAME).then((c) => c.put('./', copy));
          return res;
        })
        .catch(() => caches.match('./')),
    );
    return;
  }

  // Static assets: cache first, then network (and cache the fresh copy).
  // ignoreSearch: Flutter requests its stub service worker as
  // flutter_service_worker.js?v=<version> — it must match the cached copy.
  event.respondWith(
    caches.match(req, { ignoreSearch: true }).then(
      (cached) =>
        cached ||
        fetch(req).then((res) => {
          if (res && res.ok) {
            const copy = res.clone();
            caches.open(CACHE_NAME).then((c) => c.put(req, copy));
          }
          return res;
        }),
    ),
  );
});
