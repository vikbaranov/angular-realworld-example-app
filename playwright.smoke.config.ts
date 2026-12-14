import { defineConfig, devices } from '@playwright/test';

/**
 * Read-only smoke test of a deployed site. Set BASE_URL to the site origin.
 * It starts no server, writes no data and does not need the `realworld` submodule.
 */
export default defineConfig({
  testDir: './e2e/smoke',
  forbidOnly: true,
  retries: 2,
  reporter: 'list',
  use: {
    baseURL: process.env.BASE_URL,
    trace: 'retain-on-failure',
  },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }],
});
