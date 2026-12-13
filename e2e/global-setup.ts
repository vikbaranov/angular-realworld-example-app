import { request } from '@playwright/test';
import { randomBytes } from 'node:crypto';

/**
 * The shared suite expects the public demo backend's seeded user `johndoe`
 * with at least one article. Creates it on a fresh backend; no-op if it exists.
 */
export default async function globalSetup(): Promise<void> {
  const apiBase = process.env.API_BASE;
  const api = await request.newContext();
  try {
    const profile = await api.get(`${apiBase}/profiles/johndoe`);
    if (profile.ok()) return;

    const registered = await api.post(`${apiBase}/users`, {
      data: {
        user: {
          username: 'johndoe',
          email: 'johndoe@example.com',
          password: randomBytes(24).toString('base64url'),
        },
      },
    });
    if (!registered.ok()) throw new Error(`register johndoe: ${registered.status()} ${await registered.text()}`);
    const { token } = (await registered.json()).user;

    const article = await api.post(`${apiBase}/articles`, {
      headers: { Authorization: `Token ${token}` },
      data: {
        article: {
          title: 'Welcome to Conduit',
          description: 'Seed article for e2e tests',
          body: 'Seed article for e2e tests.',
          tagList: ['welcome'],
        },
      },
    });
    if (!article.ok()) throw new Error(`create seed article: ${article.status()} ${await article.text()}`);
  } finally {
    await api.dispose();
  }
}
