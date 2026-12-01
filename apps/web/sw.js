// Minimal service worker: makes the app installable. Nothing is cached, so the
// library is always live and signing out leaves nothing behind on the device.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));
self.addEventListener('fetch', () => {});
