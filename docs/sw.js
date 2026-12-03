// AIO Myanmar Calendar — info-site service worker (scope /).
//
// Why this file exists: the info page (calendar.aiohubpsm.app/) must be
// able to install the PWA directly from its "Install လုပ်မယ်" buttons.
// Chrome only fires `beforeinstallprompt` on a page that (a) links a
// manifest whose scope covers the page, and (b) is controlled by a
// service worker with a fetch handler. The root manifest (/manifest.json)
// covers the whole origin, and this worker satisfies (b).
//
// This worker does NOTHING else: the empty fetch listener passes every
// request straight through to the network, so it cannot change, cache or
// break any info-site page. The /app/ PWA keeps its own worker
// (/app/sw.js, scope /app/) — the more-specific scope wins there, so
// this file never touches the app itself.
self.addEventListener('fetch', function () {});
