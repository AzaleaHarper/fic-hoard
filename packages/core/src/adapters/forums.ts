import { xenforo } from './xenforo.ts';

/** SpaceBattles: forums.spacebattles.com (forum.spacebattles.com answers too). */
export const sb = xenforo({ site: 'sb', name: 'SpaceBattles', origin: 'https://forums.spacebattles.com', hosts: /^forums?\.spacebattles\.com$/ });

/** Sufficient Velocity. */
export const sv = xenforo({ site: 'sv', name: 'Sufficient Velocity', origin: 'https://forums.sufficientvelocity.com', hosts: /^forums\.sufficientvelocity\.com$/ });
