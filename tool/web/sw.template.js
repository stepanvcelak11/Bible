// Service worker webové verze – zajišťuje 100% offline běh.
//
// Šablona: tool/build_web.sh doplní VERSION (hash buildu) a FILES (soubor →
// hash obsahu). Celá aplikace (kód, písma, databáze Bible, SQLite
// WebAssembly) se uloží do mezipaměti a pak se vše obsluhuje z ní.
//
// Aktualizace je bezpečná: nová verze se nejdřív připraví celá (nezměněné
// soubory se jen zkopírují ze staré mezipaměti, stáhnou se jen změněné)
// a teprve pak převezme řízení a stará mezipaměť se smaže. Když se
// stahování přeruší (bez sítě, zavřená aplikace), zůstane funkční stará
// verze a příště se pokračuje tam, kde se skončilo.
const VERSION = '__VERSION__';
const CACHE = `bible-${VERSION}`;
const FILES = __FILES__;
// Záznam v mezipaměti s hashi souborů – je tam, jen když je verze úplná.
const MANIFEST = '__manifest__';

async function oldManifests() {
  const out = [];
  for (const key of await caches.keys()) {
    if (!key.startsWith('bible-') || key === CACHE) continue;
    const cache = await caches.open(key);
    const m = await cache.match(MANIFEST);
    if (m) out.push({ cache, files: await m.json() });
  }
  return out;
}

async function fetchFile(path) {
  for (let attempt = 0; ; attempt++) {
    try {
      const response = await fetch(new Request(path, { cache: 'reload' }));
      if (response.ok) return response;
      throw new Error(`${path}: HTTP ${response.status}`);
    } catch (e) {
      if (attempt >= 2) throw e;
    }
  }
}

/// Uloží celou verzi; při chybě vyhodí výjimku (instalace se zopakuje).
async function precache() {
  const cache = await caches.open(CACHE);
  if (await cache.match(MANIFEST)) return;
  const old = await oldManifests();
  const paths = Object.keys(FILES);
  let next = 0;
  async function worker() {
    while (next < paths.length) {
      const path = paths[next++];
      if (await cache.match(path)) continue; // z přerušeného pokusu
      let response;
      for (const o of old) {
        if (o.files[path] === FILES[path]) {
          response = await o.cache.match(path);
          if (response) break;
        }
      }
      await cache.put(path, response || (await fetchFile(path)));
    }
  }
  await Promise.all(Array.from({ length: 6 }, worker));
  await cache.put(MANIFEST, new Response(JSON.stringify(FILES), {
    headers: { 'Content-Type': 'application/json' },
  }));
}

self.addEventListener('install', (event) => {
  event.waitUntil(precache().then(() => self.skipWaiting()));
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(
        keys.filter((k) => k.startsWith('bible-') && k !== CACHE).map((k) => caches.delete(k)),
      ))
      .then(() => self.clients.claim()),
  );
});

// Stav pro aplikaci: je vše uložené pro offline?
self.addEventListener('message', (event) => {
  if (event.data !== 'offline-status') return;
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    const ready = !!(await cache.match(MANIFEST));
    event.source && event.source.postMessage({ type: 'offline-status', ready });
  })());
});

async function fromAnyCache(request) {
  const own = await caches.open(CACHE);
  return (await own.match(request, { ignoreSearch: true })) ||
    (await caches.match(request, { ignoreSearch: true }));
}

self.addEventListener('fetch', (event) => {
  const request = event.request;
  const url = new URL(request.url);
  if (request.method !== 'GET' || url.origin !== self.location.origin) return;
  // Studijní balíček si aplikace ukládá sama do databáze – necachovat dvakrát.
  if (url.pathname.includes('/data/')) return;

  event.respondWith((async () => {
    // Navigace (otevření aplikace) → vždy index.html z mezipaměti.
    if (request.mode === 'navigate') {
      const own = await caches.open(CACHE);
      return (await own.match('./')) || (await own.match('index.html')) ||
        (await caches.match('./')) || (await caches.match('index.html')) ||
        fetch(request);
    }
    const cached = await fromAnyCache(request);
    if (cached) return cached;
    // Cokoli dalšího (nepředpokládané soubory) – ze sítě a uložit.
    const response = await fetch(request);
    if (response.ok) (await caches.open(CACHE)).put(request, response.clone());
    return response;
  })());
});
