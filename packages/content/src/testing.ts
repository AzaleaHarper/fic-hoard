/** Entry point for the test build: exposes the script so a test can run it with its own platform. */
import { start } from './main.ts';
import { makeConnectionCode, parseConnectionCode, statusOfPage } from './platform.ts';

(globalThis as any).FicHoardContent = { start, makeConnectionCode, parseConnectionCode, statusOfPage };
