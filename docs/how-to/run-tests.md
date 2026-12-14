# Run the tests

Run the commands in this guide from the repository root. First, run `bun run setup` one time.

## Run the unit tests

The unit tests use Vitest with jsdom. Vitest runs the files `src/**/*.spec.ts`. `src/test-setup.ts` initializes the Angular test environment.

1. To run the tests one time, enter:

   ```bash
   bun run test --run
   ```

2. To run the tests in watch mode, enter:

   ```bash
   bun run test
   ```

3. To get a coverage report, enter:

   ```bash
   bun run test:coverage
   ```

   Vitest writes the HTML report to `coverage/`.

## Build the app

1. Enter:

   ```bash
   bun run build
   ```

2. Find the output in `dist/angular-conduit/browser`.

## Run the e2e tests

The e2e tests use Playwright. The specs are in the `realworld` submodule, in `realworld/specs/e2e`. Each run uses a new docker compose stack.

1. Make sure that Docker runs.

2. Enter:

   ```bash
   make test-e2e
   ```

3. If a test fails, open the report:

   ```bash
   bun run test:e2e:report
   ```

`make test-e2e` does these steps:

1. It gets the `realworld` submodule if it is not there.
2. It installs the dependencies if `node_modules` is not there.
3. It starts the compose project `realworld-frontend-e2e` with the `test` profile. The `web` port is `18000`.
4. It runs Playwright in the `e2e` container against `http://web:8080`.
5. It removes the stack and its volumes.

Before the tests, `e2e/global-setup.ts` creates the user `johndoe` with one article. The shared specs need this user.

### Run the e2e tests against a running stack

1. Start the stack:

   ```bash
   make up
   ```

2. Run Playwright on your computer against the stack:

   ```bash
   BASE_URL=http://localhost:8000 bun run test:e2e
   ```

If `BASE_URL` is not set, Playwright starts the dev server at `http://localhost:4200`. The dev server sends `/api` to `http://localhost:8080`. The compose stack does not publish that port.

## Excluded tests

The normal e2e run does not run all specs:

| Excluded tests                                        | How                                            | Reason                                                                     |
| ----------------------------------------------------- | ---------------------------------------------- | -------------------------------------------------------------------------- |
| Tests with the `@security` tag                        | `--grep-invert @security` (default `E2E_ARGS`) | The security workflow runs them separately.                                |
| `error-handling.spec.ts`, `user-fetch-errors.spec.ts` | `testIgnore` in `playwright.config.ts`         | They mock the public demo API by its URL. This app does not call that URL. |
| `should require login to post comment`                | `grepInvert` in `playwright.config.ts`         | Its locator also matches the "Sign in" link in the header.                 |

## Run the security tests

The security tests are the `@security` tests in `realworld/specs/e2e/xss-security.spec.ts`.

1. Enter:

   ```bash
   make test-e2e E2E_ARGS="--grep @security"
   ```

The `Security Tests` workflow (`.github/workflows/security-tests.yml`) runs the same command. It runs on a push to `main` and on a pull request to `main`. It uploads the Playwright report as the artifact `security-test-report`.

## Related

- [CI workflows](../reference/ci.md)
- [Commands](../reference/commands.md)
