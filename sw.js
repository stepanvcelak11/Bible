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
const VERSION = '8276b6d182bb';
const CACHE = `bible-${VERSION}`;
const FILES = {
  "./": "497ea6b66ac30bd2",
  "assets/AssetManifest.bin": "e3633e2be863031a",
  "assets/AssetManifest.bin.json": "5491d2ddcd4d0b24",
  "assets/FontManifest.json": "94cc3bdf9d388ecc",
  "assets/assets/content/book_intros.json": "115476094b136c96",
  "assets/assets/content/chapter_notes/01.json": "f01abea8acdeae3d",
  "assets/assets/content/chapter_notes/02.json": "be1629a3114fec79",
  "assets/assets/content/chapter_notes/03.json": "d27d8080a894c5fd",
  "assets/assets/content/chapter_notes/04.json": "9e7372dc9736aa1a",
  "assets/assets/content/chapter_notes/05.json": "2e8feab90fdee5a0",
  "assets/assets/content/chapter_notes/06.json": "0b3e75076b959b6d",
  "assets/assets/content/chapter_notes/07.json": "c349dfc094a15ba8",
  "assets/assets/content/chapter_notes/08.json": "6c704797e9d3a82b",
  "assets/assets/content/chapter_notes/09.json": "07b0b7438b989736",
  "assets/assets/content/chapter_notes/10.json": "7349c1306f8bf32a",
  "assets/assets/content/chapter_notes/11.json": "a396bd1f0ccb4fa2",
  "assets/assets/content/chapter_notes/12.json": "1da3986671925b4b",
  "assets/assets/content/chapter_notes/13.json": "a0ec2cd9ba91a432",
  "assets/assets/content/chapter_notes/14.json": "2af4fd50d51c6c6f",
  "assets/assets/content/chapter_notes/15.json": "e9ec3286dd7f1d7e",
  "assets/assets/content/chapter_notes/16.json": "4eeb2bb804c71220",
  "assets/assets/content/chapter_notes/17.json": "44e117467388f619",
  "assets/assets/content/chapter_notes/18.json": "c5955bd7f4cb67db",
  "assets/assets/content/chapter_notes/19.json": "f775a71da6c590ae",
  "assets/assets/content/chapter_notes/20.json": "f615ed4b1b8e52d6",
  "assets/assets/content/chapter_notes/21.json": "22a4db393be8892e",
  "assets/assets/content/chapter_notes/22.json": "462654500be005c9",
  "assets/assets/content/chapter_notes/23.json": "7193a6b6915f5b0e",
  "assets/assets/content/chapter_notes/24.json": "8773a33037bbc3ba",
  "assets/assets/content/chapter_notes/25.json": "20fd77bd7b40ce33",
  "assets/assets/content/chapter_notes/26.json": "f1a935336de50822",
  "assets/assets/content/chapter_notes/27.json": "099e5e199b47ae8d",
  "assets/assets/content/chapter_notes/28.json": "71c3423a72d5f427",
  "assets/assets/content/chapter_notes/29.json": "70042ba182e2ddbb",
  "assets/assets/content/chapter_notes/30.json": "38a03f40e3265e4c",
  "assets/assets/content/chapter_notes/31.json": "c426119e1de7e510",
  "assets/assets/content/chapter_notes/32.json": "5a208ba2c61cae8b",
  "assets/assets/content/chapter_notes/33.json": "f40398a4e2eb3e1a",
  "assets/assets/content/chapter_notes/34.json": "dc61a7e53b4d08ca",
  "assets/assets/content/chapter_notes/35.json": "f239a13792a464d8",
  "assets/assets/content/chapter_notes/36.json": "ddc7bcf555750089",
  "assets/assets/content/chapter_notes/37.json": "1b73692650877e18",
  "assets/assets/content/chapter_notes/38.json": "6e0f1be92093dc8a",
  "assets/assets/content/chapter_notes/39.json": "211d44ea6f276988",
  "assets/assets/content/chapter_notes/40.json": "e62ba15bdd4d0d45",
  "assets/assets/content/chapter_notes/41.json": "9af660ccb3dd3d48",
  "assets/assets/content/chapter_notes/42.json": "f3d8769999747b0c",
  "assets/assets/content/chapter_notes/43.json": "cf6f233cbd47e266",
  "assets/assets/content/chapter_notes/44.json": "38151124b266b0ac",
  "assets/assets/content/chapter_notes/45.json": "2b988fdfa6455143",
  "assets/assets/content/chapter_notes/46.json": "ba62a205c1de5c03",
  "assets/assets/content/chapter_notes/47.json": "6dad0861a7992bcb",
  "assets/assets/content/chapter_notes/48.json": "7f5614b973f53618",
  "assets/assets/content/chapter_notes/49.json": "0f6dd679a1396bd5",
  "assets/assets/content/chapter_notes/50.json": "5999630e4d816b0c",
  "assets/assets/content/chapter_notes/51.json": "83c58b5d3812ebd9",
  "assets/assets/content/chapter_notes/52.json": "b214e9563f5494c8",
  "assets/assets/content/chapter_notes/53.json": "8694593090fe958d",
  "assets/assets/content/chapter_notes/54.json": "648d67599471b241",
  "assets/assets/content/chapter_notes/55.json": "c6a9a531db665c2f",
  "assets/assets/content/chapter_notes/56.json": "c3f571463359f13b",
  "assets/assets/content/chapter_notes/57.json": "465bbbb61558e1ef",
  "assets/assets/content/chapter_notes/58.json": "fd346dff58b44c3c",
  "assets/assets/content/chapter_notes/59.json": "56be94b51d590ebc",
  "assets/assets/content/chapter_notes/60.json": "ff64c4693f6f7f27",
  "assets/assets/content/chapter_notes/61.json": "7d9d73d3b7e700f1",
  "assets/assets/content/chapter_notes/62.json": "1716753a03c7b044",
  "assets/assets/content/chapter_notes/63.json": "214860ca08c89843",
  "assets/assets/content/chapter_notes/64.json": "1c62c284bc28d121",
  "assets/assets/content/chapter_notes/65.json": "67cf15f1b8aa0846",
  "assets/assets/content/chapter_notes/66.json": "24db4a8161d7350e",
  "assets/assets/content/church_year.json": "4209c6488e957120",
  "assets/assets/content/concepts.json": "4ae5d3ba9faa2c31",
  "assets/assets/content/connections.json": "31d46624ab74d92b",
  "assets/assets/content/courses.json": "66c060594e00d9f1",
  "assets/assets/content/harmony.json": "2b7589ab2df23f16",
  "assets/assets/content/illustrations.json": "a307f95ab9017a7c",
  "assets/assets/content/notes.json": "d71c4f7a4232f9d7",
  "assets/assets/content/paragraphs.json": "123e3b8c0a15b58d",
  "assets/assets/content/people.json": "c5f62b241d8021ce",
  "assets/assets/content/plans.json": "c7c48af1c3625b87",
  "assets/assets/content/questions.json": "a6dc2fa05abf5d1d",
  "assets/assets/content/quiz.json": "080db672af9f1eb3",
  "assets/assets/content/reflections.json": "b7596cf343eceff8",
  "assets/assets/content/scenes.json": "6b693ea18ee9dfe6",
  "assets/assets/content/situations.json": "1176733750c1768b",
  "assets/assets/content/stories.json": "ee883d86516c5a0c",
  "assets/assets/content/story.json": "7f5b7cca08bcc8f1",
  "assets/assets/content/tables.json": "f15f047f5dc25bdb",
  "assets/assets/content/threads.json": "e19897cfb878896c",
  "assets/assets/content/topics.json": "49a2c172fc5c2c3c",
  "assets/assets/db/.gitkeep": "e3b0c44298fc1c14",
  "assets/assets/db/bible.db": "3c13a82c9c46dc54",
  "assets/assets/db/bible_manifest.json": "0a88fb87b00c8215",
  "assets/assets/db/catalog.json": "e9b90c6102f73500",
  "assets/assets/db/study_manifest.json": "227011d684d9f2c7",
  "assets/assets/fonts/Inter.ttf": "29160a80ff49ddca",
  "assets/assets/fonts/Literata.ttf": "b41138c9373112f3",
  "assets/assets/fonts/extra/AtkinsonHyperlegible-Bold.ttf": "771340bf555c1192",
  "assets/assets/fonts/extra/AtkinsonHyperlegible.ttf": "dc7407b05e5e4acc",
  "assets/assets/fonts/extra/EBGaramond.ttf": "6dd0cb123265e453",
  "assets/assets/map/.gitkeep": "e3b0c44298fc1c14",
  "assets/assets/map/basemap.json": "946b6de6c32a5f34",
  "assets/assets/map/places.json": "720c581e01cc59e4",
  "assets/fonts/MaterialIcons-Regular.otf": "00fde3671a586478",
  "assets/fonts/fallback/Roboto-Regular.ttf": "79e851404657dac2",
  "assets/shaders/ink_sparkle.frag": "2dca5ab93d4ec29e",
  "assets/shaders/stretch_effect.frag": "ab412f07a5b9b50b",
  "canvaskit/canvaskit.js": "bb559f6080c7d312",
  "canvaskit/canvaskit.wasm": "fbed517a43e82452",
  "drift_worker.js": "f450d96062b09f5c",
  "favicon.png": "7ab83da04f69400d",
  "flutter.js": "2beb1ce6b159c715",
  "flutter_bootstrap.js": "2ea477a2a85cef7d",
  "icons/Icon-192.png": "f413512c79c11bd6",
  "icons/Icon-512.png": "94a923b82400a51d",
  "icons/Icon-maskable-192.png": "2c9def9828dbd262",
  "icons/Icon-maskable-512.png": "88a73a0f28b6b1f6",
  "icons/apple-touch-icon.png": "24886b21281d8fb6",
  "index.html": "497ea6b66ac30bd2",
  "main.dart.js": "6fe47c216c1509b1",
  "manifest.json": "3517d53609d5d575",
  "sqlite3.wasm": "efd308be92a34f3a",
  "version.json": "dca6cc2d11db89b9"
};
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
