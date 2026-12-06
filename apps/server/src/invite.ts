// Create invite codes for an instance running with SIGNUP=invite (the default).
//   node apps/server/src/invite.ts [count] [note]
// Inside the container: docker exec <name> node apps/server/src/invite.ts 3 "for friends"
import { createInvite } from './auth.ts';
import { openDb } from './db.ts';

const count = Math.min(100, Math.max(1, Number(process.argv[2] ?? 1) || 1));
const note = process.argv[3] ?? null;
const db = openDb(process.env.FICHOARD_DB ?? 'fic-hoard.db');
for (let i = 0; i < count; i++) console.log(createInvite(db, note, new Date().toISOString()));
