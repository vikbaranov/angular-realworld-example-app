import { defineConfig } from '@playwright/test';
import { baseConfig } from './realworld/specs/e2e/playwright.base';

/**
 * Angular-specific Playwright configuration.
 * Extends the shared RealWorld base config. Set BASE_URL to test an already
 * running app (e.g. the docker compose stack) instead of the dev server; the
 * API is expected at `${BASE_URL}/api` unless API_BASE is set.
 */
const baseURL = process.env.BASE_URL || 'http://localhost:4200';
process.env.API_BASE ||= `${baseURL}/api`;

export default defineConfig({
  ...baseConfig,
  testDir: './realworld/specs/e2e',
  // These specs mock the public demo API by its hardcoded URL, which this app never calls.
  testIgnore: ['**/error-handling.spec.ts', '**/user-fetch-errors.spec.ts'],
  globalSetup: './e2e/global-setup.ts',

  use: {
    ...baseConfig.use,
    baseURL,
  },

  projects: baseConfig.projects?.map(project => ({
    ...project,
    // Its locator also matches the header's "Sign in" link (strict mode violation) whatever the backend.
    grepInvert: /should require login to post comment/,
  })),

  webServer: process.env.BASE_URL
    ? undefined
    : {
        command: 'npm run start',
        url: 'http://localhost:4200',
        reuseExistingServer: !process.env.CI,
        timeout: 120_000,
      },
});
