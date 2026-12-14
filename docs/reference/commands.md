# Commands

Run the commands from the repository root. The package manager is Bun.

## Package scripts

Run a script with `bun run <script>`.

| Script              | Command                                                     | Function                                                                                      |
| ------------------- | ----------------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| `setup`             | `git submodule init && git submodule update && bun install` | Gets the `realworld` submodule and installs the dependencies.                                 |
| `start`             | `ng serve`                                                  | Starts the dev server at `http://localhost:4200`. It sends `/api` to `http://localhost:8080`. |
| `build`             | `ng build`                                                  | Builds the production app to `dist/angular-conduit/browser`.                                  |
| `test`              | `vitest`                                                    | Runs the unit tests in watch mode. Add `--run` to run them one time.                          |
| `test:ui`           | `vitest --ui`                                               | Runs the unit tests with the Vitest UI.                                                       |
| `test:coverage`     | `vitest --coverage`                                         | Runs the unit tests and writes a coverage report to `coverage/`.                              |
| `test:e2e`          | `playwright test --grep-invert @security`                   | Runs the e2e tests without the `@security` tests.                                             |
| `test:e2e:security` | `playwright test --grep @security`                          | Runs only the `@security` tests.                                                              |
| `test:e2e:ui`       | `playwright test --ui`                                      | Runs the e2e tests with the Playwright UI.                                                    |
| `test:e2e:headed`   | `playwright test --headed`                                  | Runs the e2e tests in a visible browser.                                                      |
| `test:e2e:debug`    | `playwright test --debug`                                   | Runs the e2e tests with the Playwright inspector.                                             |
| `test:e2e:report`   | `playwright show-report`                                    | Opens the last Playwright HTML report.                                                        |
| `test:e2e:disabled` | `cat e2e/DISABLED_TESTS.md`                                 | Shows `e2e/DISABLED_TESTS.md`.                                                                |
| `format`            | `prettier --write ...`                                      | Formats the `ts`, `html`, `css`, `json`, and `md` files.                                      |
| `format:check`      | `prettier --check ...`                                      | Checks the format. It does not change files.                                                  |
| `prepare`           | `husky install`                                             | Installs the Git hooks. `bun install` runs it.                                                |

The `format` scripts do not include `realworld/`.

The `test:e2e*` scripts use `http://localhost:4200` and start the dev server. To test a running app, set `BASE_URL`. For example: `BASE_URL=http://localhost:8000 bun run test:e2e`. The API base is `${BASE_URL}/api`. To change it, set `API_BASE`.

## Make targets

| Target     | Function                                                                                 |
| ---------- | ---------------------------------------------------------------------------------------- |
| `up`       | Builds and starts the app with the backend in docker compose at `http://localhost:8000`. |
| `down`     | Stops and removes the compose containers. It keeps the volumes.                          |
| `test-e2e` | Runs the Playwright e2e tests against a new compose stack. Then it removes the stack.    |

## Make variables

| Variable   | Default                   | Used by    | Function                                                                        |
| ---------- | ------------------------- | ---------- | ------------------------------------------------------------------------------- |
| `E2E_ARGS` | `--grep-invert @security` | `test-e2e` | Arguments for `playwright test`. Use `--grep @security` for the security tests. |

## Environment variables

| Variable   | Default                 | Used by                | Function                                                     |
| ---------- | ----------------------- | ---------------------- | ------------------------------------------------------------ |
| `WEB_PORT` | `8000`                  | `docker-compose.yaml`  | The host port of the `web` service. `test-e2e` sets `18000`. |
| `BASE_URL` | `http://localhost:4200` | `playwright.config.ts` | The app URL for the e2e tests.                               |
| `API_BASE` | `${BASE_URL}/api`       | `playwright.config.ts` | The API URL for the e2e tests.                               |
