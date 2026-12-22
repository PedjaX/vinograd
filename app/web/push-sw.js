// Prima obaveštenja i kad aplikacija nije otvorena. Ne čuva datoteke aplikacije.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));

self.addEventListener('push', (e) => {
  let m = {};
  try { m = e.data.json(); } catch (_) {}
  e.waitUntil(self.registration.showNotification(m.title || 'Vinograd', {
    body: m.body || '',
    tag: m.tag || 'vinograd',
    renotify: true,
    icon: 'icons/Icon-192.png?v=2',
    badge: 'icons/badge-96.png?v=2', // bela silueta: Android boji samo oblik
    lang: 'sr-Latn',
  }));
});

self.addEventListener('notificationclick', (e) => {
  e.notification.close();
  e.waitUntil((async () => {
    const open = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    if (open.length) return open[0].focus();
    return self.clients.openWindow(self.registration.scope);
  })());
});

// Pregledač je zamenio pretplatu: javi serveru novu adresu.
self.addEventListener('pushsubscriptionchange', (e) => {
  e.waitUntil((async () => {
    const { key } = await (await fetch('api/push/key')).json();
    const sub = e.newSubscription
      || await self.registration.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: key });
    await fetch('api/push', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ ...sub.toJSON(), lang: 'sr-Latn' }),
    });
  })());
});
