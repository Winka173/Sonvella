/* Generated into the build with an integrity manifest. Each app scope owns its caches. */
const files = new Map(Object.entries(__FILES__).map(([path, integrity]) =>
  [new URL(path, self.registration.scope).href, integrity]));
const prefix = 'sonvella-starter:' + self.registration.scope + ':';
const name = prefix + '__VERSION__';

self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(name);
    try {
      const entries = Array.from(files);
      for (let i = 0; i < entries.length; i += 4) {
        await cache.addAll(entries.slice(i, i + 4).map(([url, integrity]) =>
          new Request(url, {integrity, cache: 'reload', credentials: 'same-origin'})));
      }
    } catch (error) {
      await caches.delete(name);
      throw error;
    }
  })());
});
self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    for (const key of await caches.keys()) {
      if (key.startsWith(prefix) && key !== name) await caches.delete(key);
    }
    await self.clients.claim();
  })());
});

async function respond(request, key) {
  const cache = await caches.open(name);
  const stored = await cache.match(key);
  if (!stored) return fetch(request);
  const range = request.headers.get('range');
  if (!range) return stored;
  const match = /^bytes=(\d*)-(\d*)$/.exec(range);
  if (!match || (!match[1] && !match[2])) return fetch(request);
  const data = await stored.arrayBuffer();
  const start = match[1] ? Number(match[1]) : Math.max(0, data.byteLength - Number(match[2]));
  const end = match[1] && match[2] ? Math.min(Number(match[2]), data.byteLength - 1) : data.byteLength - 1;
  if (start > end || start >= data.byteLength) {
    return new Response(null, {status: 416, headers: {'Content-Range': 'bytes */' + data.byteLength}});
  }
  return new Response(data.slice(start, end + 1), {status: 206, headers: {
    'Content-Type': stored.headers.get('Content-Type') || 'application/octet-stream',
    'Content-Length': String(end - start + 1),
    'Content-Range': 'bytes ' + start + '-' + end + '/' + data.byteLength,
    'Accept-Ranges': 'bytes'
  }});
}

self.addEventListener('fetch', event => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (!url.href.startsWith(self.registration.scope)) return;
  url.search = '';
  const key = request.mode === 'navigate' ? new URL('index.html', self.registration.scope).href : url.href;
  if (files.has(key)) event.respondWith(respond(request, key));
});
