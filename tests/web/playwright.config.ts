import { defineConfig, devices } from '@playwright/test';

/**
 * The web app as a browser gets it: the Flutter build (apps/app/build/web), served by the real
 * server under its real content policy. Build it first: `flutter build web --no-web-resources-cdn`
 * in apps/app.
 */
export default defineConfig({
  testDir: '.',
  outputDir: './out',
  globalSetup: './built.ts',
  fullyParallel: true,
  forbidOnly: Boolean(process.env.CI),
  retries: 0,
  reporter: process.env.CI ? [['list'], ['github']] : [['list']],
  use: {
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
  },
  projects: [
    { name: 'phone', use: { ...devices['Desktop Chrome'], viewport: { width: 412, height: 914 } } },
    { name: 'wide', use: { ...devices['Desktop Chrome'], viewport: { width: 1280, height: 800 } } },
  ],
});
