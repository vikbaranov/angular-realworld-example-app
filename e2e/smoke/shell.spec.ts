import { expect, test } from '@playwright/test';

test('home page shows the application shell', async ({ page, baseURL }) => {
  expect(baseURL, 'BASE_URL').toBeTruthy();
  const origin = new URL(baseURL!).origin;

  // API responses do not count: the shell must render when the API is down.
  const failedAssets: string[] = [];
  page.on('response', response => {
    const url = new URL(response.url());
    if (url.origin === origin && !url.pathname.startsWith('/api/') && response.status() >= 400) {
      failedAssets.push(`${response.status()} ${url.pathname}`);
    }
  });

  await page.goto('/');

  await expect(page).toHaveTitle('Conduit');
  await expect(page.locator('app-layout-header .navbar-brand')).toBeVisible();
  await expect(page.locator('app-layout-footer footer')).toBeVisible();
  expect(failedAssets).toEqual([]);
});
