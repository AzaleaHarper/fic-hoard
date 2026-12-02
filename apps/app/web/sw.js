// The web app before this one registered a service worker at this address (it cached nothing; it
// was there so that the app could be installed). This app does not need one: a browser that still
// has the old one fetches this in its place, and this one takes itself away.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (event) => event.waitUntil(self.registration.unregister()));
