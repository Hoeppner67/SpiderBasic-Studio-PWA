"use strict";
const CACHE = "sbstudio-pwa-acceptance-021-v1";
const PROBE = new URL("probe.txt", self.registration.scope).href;
self.addEventListener("install", event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    await cache.add(new Request(PROBE, {cache: "reload"}));
    await self.skipWaiting();
  })());
});
self.addEventListener("activate", event => {
  event.waitUntil(self.clients.claim());
});
self.addEventListener("fetch", event => {
  if (event.request.method !== "GET" || event.request.url !== PROBE) return;
  event.respondWith((async () => {
    const cached = await (await caches.open(CACHE)).match(PROBE);
    if (!cached) return Response.error();
    const headers = new Headers(cached.headers);
    headers.set("X-SBStudio-Test", "cache");
    return new Response(cached.body, {status: cached.status, headers});
  })());
});
