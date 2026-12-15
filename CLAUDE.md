# Angular RealWorld Example App

## Commands

```bash
bun run setup         # Init submodules + install deps (run after clone or after realworld submodule update)
bun run start         # Dev server at localhost:4200
bun run test          # Unit tests (Vitest)
bun run test:e2e      # E2E tests (Playwright) against the dev server
make up               # App + backend in docker compose at localhost:8000
make test-e2e         # E2E tests against a fresh docker compose stack
BASE_URL=https://<site> bun run test:smoke  # Read-only smoke test of a deployed site
bun run format        # Format code with Prettier
bun run format:check  # Check formatting without writing
```

## Code Style

- Run `bun run format` before presenting code to the user.

## Debug Interface

E2E tests use `window.__conduit_debug__` to access app state. See `e2e/helpers/debug.ts` for helpers and implementation examples for Angular/React/Vue.
