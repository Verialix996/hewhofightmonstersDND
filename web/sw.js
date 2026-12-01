// Offline support. Bump VERSION if you add or rename files, so old caches are cleaned up.
const VERSION = "hwfwm-v2";
const FILES = [
  "./",
  "./index.html",
  "./css/style.css",
  "./js/app.js",
  "./js/rules.js",
  "./js/store.js",
  "./js/examples.js",
  "./manifest.webmanifest",
  "./icons/icon-180.png",
  "./icons/icon-192.png",
  "./icons/icon-512.png",
];

self.addEventListener("install", (event) => {
  event.waitUntil(caches.open(VERSION).then((c) => c.addAll(FILES)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== VERSION).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

// Network first, so you always get the latest version when online; the cache is the offline fallback.
// "no-cache" makes the browser check with the server instead of reusing its own HTTP cache (GitHub Pages allows 10 min).
self.addEventListener("fetch", (event) => {
  const { request } = event;
  if (request.method !== "GET" || new URL(request.url).origin !== self.location.origin) return;
  event.respondWith(
    caches.open(VERSION).then((cache) =>
      fetch(request, { cache: "no-cache" })
        .then((res) => {
          if (res.ok) cache.put(request, res.clone());
          return res;
        })
        .catch(async () => (await cache.match(request, { ignoreSearch: true })) ?? Response.error())
    )
  );
});
