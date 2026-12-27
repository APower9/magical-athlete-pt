// Rede primeiro (sempre atualizado); cache quando estiver offline.
const C = "guia-v3";
const IMG = "https://qdrowqjwxmreywqctkzm.supabase.co/storage/v1/object/public/cartas/";
self.addEventListener("install", e => e.waitUntil(caches.open(C).then(c => c.addAll(["./", "art.js", "manifest.webmanifest", "icon.svg"])).then(() => self.skipWaiting())));
self.addEventListener("activate", e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(n => n.startsWith("guia-") && n !== C).map(n => caches.delete(n)))).then(() => self.clients.claim())));
self.addEventListener("fetch", e => {
  // Imagens públicas das cartas: o nome do arquivo muda a cada troca, então o cache pode vir primeiro.
  if (e.request.method === "GET" && e.request.url.startsWith(IMG)) {
    e.respondWith(caches.match(e.request).then(m => m || fetch(e.request).then(r => {
      if (r.ok) { const k = r.clone(); e.waitUntil(caches.open(C).then(c => c.put(e.request, k))); }
      return r;
    })));
    return;
  }
  if (e.request.method !== "GET" || !e.request.url.startsWith(self.registration.scope)) return;
  e.respondWith(fetch(e.request).then(r => {
    if (r.ok) { const k = r.clone(); e.waitUntil(caches.open(C).then(c => c.put(e.request, k))); }
    return r;
  }).catch(() => caches.match(e.request, { ignoreSearch: true })));
});
