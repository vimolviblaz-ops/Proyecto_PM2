const CACHE = 'abastozona-assets-__BUILD_VERSION__';
self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const response = await fetch('offline-assets.json', { cache: 'no-store' });
    if (!response.ok) throw new Error('No se encontró la lista de recursos offline');
    const files = await response.json();
    const cache = await caches.open(CACHE);
    await cache.addAll(files);
    await self.skipWaiting();
  })());
});
self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    for (const key of await caches.keys()) {
      if (key.startsWith('abastozona-assets-') && key !== CACHE) await caches.delete(key);
    }
    await self.clients.claim();
  })());
});
self.addEventListener('fetch', event => {
  if (event.request.method !== 'GET' || new URL(event.request.url).origin !== self.location.origin) return;
  event.respondWith((async () => {
    const cache = await caches.open(CACHE);
    // La navegación en línea comprueba si hay una nueva versión del sitio.
    if (event.request.mode === 'navigate') {
      try { return await fetch(event.request); }
      catch { return await cache.match('index.html') ?? Response.error(); }
    }
    return await cache.match(event.request, { ignoreSearch: true }) ?? fetch(event.request);
  })());
});
