COMPOSE := docker compose

## up: build and start the app with its backend at http://localhost:8000
.PHONY: up
up:
	$(COMPOSE) up -d --build --wait web

.PHONY: down
down:
	$(COMPOSE) down

E2E_COMPOSE := docker compose -p realworld-frontend-e2e --profile test
E2E_ENV := WEB_PORT=18000
E2E_ARGS ?= --grep-invert @security

## test-e2e: run the Playwright e2e tests against a fresh docker compose stack (E2E_ARGS='--grep @security' for the security suite)
.PHONY: test-e2e
test-e2e:
	@test -f realworld/specs/e2e/playwright.base.ts || git submodule update --init realworld
	@test -d node_modules || bun install --frozen-lockfile
	@$(E2E_ENV) $(E2E_COMPOSE) up -d --build --wait web || { $(E2E_COMPOSE) logs; $(E2E_COMPOSE) down -v; exit 1; }; \
	$(E2E_ENV) $(E2E_COMPOSE) run --rm e2e npx playwright test $(E2E_ARGS); status=$$?; \
	[ $$status -eq 0 ] || $(E2E_COMPOSE) logs api web; \
	$(E2E_COMPOSE) down -v --remove-orphans; exit $$status
