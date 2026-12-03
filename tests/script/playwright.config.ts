import { defineConfig, devices } from '@playwright/test';

/**
 * The browser script (packages/content) in a browser, on sample pages of the fic sites, against
 * a real server; and what the app's reader runs in a site's page (the same reading of a page,
 * only ever asked). Build them first: `npm run build`.
 */
export default defineConfig({
  testDir: '.',
  outputDir: './out',
  globalSetup: './built.ts',
  // One reader, one browser, one hoard: each step stands on the one before.
  fullyParallel: false,
  workers: 1,
  forbidOnly: Boolean(process.env.CI),
  retries: 0,
  reporter: process.env.CI ? [['list'], ['github']] : [['list']],
  use: {
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
  },
  projects: [{ name: 'browser', use: { ...devices['Desktop Chrome'], viewport: { width: 1280, height: 800 } } }],
});
