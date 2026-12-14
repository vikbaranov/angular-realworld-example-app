# CI workflows

The workflows are in `.github/workflows/`.

## Workflows

| File                 | Name           | Triggers                                           | Jobs                                                    |
| -------------------- | -------------- | -------------------------------------------------- | ------------------------------------------------------- |
| `ci.yml`             | CI             | Pull request to any branch                         | `unit` (Unit tests), `build` (Build), `e2e` (E2E tests) |
| `deploy.yml`         | Deploy         | Push to `main`                                     | `deploy` (Deploy)                                       |
| `lint.yml`           | Format Check   | Push and pull request to `main` or `master`        | `format`                                                |
| `security-tests.yml` | Security Tests | Push and pull request to `main`                    | `security-tests`                                        |
| `spec-freshness.yml` | Spec freshness | Schedule `0 */6 * * *` (every 6 hours), manual run | `check` (Spec is at upstream HEAD)                      |

`lint.yml`, `security-tests.yml`, and `spec-freshness.yml` come from the upstream repository.

## Jobs

| Job              | Command                                                            | Artifacts                                                                  |
| ---------------- | ------------------------------------------------------------------ | -------------------------------------------------------------------------- |
| `unit`           | `bun run test --run`                                               | None                                                                       |
| `build`          | `bun run build`                                                    | None                                                                       |
| `e2e`            | `make test-e2e`                                                    | `playwright-report` on failure, 14 days                                    |
| `deploy`         | Build, upload to S3, invalidate CloudFront                         | None                                                                       |
| `format`         | `bun run format:check`                                             | None                                                                       |
| `security-tests` | `make test-e2e E2E_ARGS="--grep @security"`                        | `security-test-report` always, `security-test-results` on failure, 30 days |
| `check`          | Compares the `realworld` submodule commit with the upstream `HEAD` | None                                                                       |

When `check` fails, a newer RealWorld spec exists. To fix it, run `git submodule update --remote realworld` and commit the new submodule commit.

For the deploy steps, see [Deploy the app](../how-to/deploy.md).

## Deploy settings

| Setting     | Value                                                                |
| ----------- | -------------------------------------------------------------------- |
| Concurrency | Group `deploy`. A new run waits. It does not cancel the current run. |
| Permissions | `contents: read`, `id-token: write`                                  |
| AWS region  | `us-east-1`                                                          |

## Repository variables

| Variable                   | Used by      | Value                                                                                        |
| -------------------------- | ------------ | -------------------------------------------------------------------------------------------- |
| `FRONTEND_DEPLOY_ROLE_ARN` | `deploy.yml` | The ARN of the IAM role for OIDC. For example: `arn:aws:iam::<account-id>:role/<role-name>`. |

The workflows use no repository secrets.

## SSM parameters

| Parameter                                   | Used by      | Value                            |
| ------------------------------------------- | ------------ | -------------------------------- |
| `/infra/dev/us-east-1/edge/bucket_name`     | `deploy.yml` | The S3 bucket for the app files. |
| `/infra/dev/us-east-1/edge/distribution_id` | `deploy.yml` | The CloudFront distribution ID.  |
