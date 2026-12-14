# Deploy the app

The `Deploy` workflow (`.github/workflows/deploy.yml`) deploys the app to AWS. It runs on each push to `main`.

## Before you start

Make sure that these items exist:

| Item                                                      | Value                                              |
| --------------------------------------------------------- | -------------------------------------------------- |
| Repository variable `FRONTEND_DEPLOY_ROLE_ARN`            | The ARN of the IAM role that the workflow assumes. |
| SSM parameter `/infra/dev/us-east-1/edge/bucket_name`     | The name of the S3 bucket.                         |
| SSM parameter `/infra/dev/us-east-1/edge/distribution_id` | The ID of the CloudFront distribution.             |

The IAM role must trust the GitHub OIDC provider for this repository. The SSM parameters are in `us-east-1`.

## Deploy

1. Open a pull request to `main`.
2. Wait until the checks pass.
3. Merge the pull request.

The merge starts the `Deploy` workflow. Only one deploy runs at a time. A new deploy waits for the current deploy to finish.

The workflow does these steps:

1. It builds the app with `bun run build`.
2. It gets AWS credentials through OIDC. It assumes the role in `FRONTEND_DEPLOY_ROLE_ARN`.
3. It reads the bucket name and the distribution ID from SSM.
4. It uploads all files except `index.html` with `Cache-Control: public,max-age=31536000,immutable`.
5. It uploads `index.html` with `Cache-Control: no-cache`.
6. It invalidates `/index.html` in CloudFront.

The order is important. The new `index.html` refers to the new hashed files. Thus the workflow uploads these files first.

## Verify the deploy

1. Find the run of the merge commit:

   ```bash
   gh run list --workflow deploy.yml --branch main --limit 5
   ```

2. Watch the run until it ends:

   ```bash
   gh run watch <run-id>
   ```

3. Make sure that the run status is `success`.

4. Get the domain of the distribution:

   ```bash
   aws cloudfront get-distribution --id <distribution-id> --query Distribution.DomainName --output text
   ```

5. Make sure that `index.html` has the correct cache header:

   ```bash
   curl -sI https://<distribution-domain>/ | grep -i cache-control
   ```

   The output must show `no-cache`.

6. Make sure that the API responds through CloudFront:

   ```bash
   curl -s https://<distribution-domain>/api/tags
   ```

7. Open `https://<distribution-domain>` in the browser.

## Restore an earlier version

To restore an earlier version, deploy an earlier commit again. Use one of these procedures.

### Run an earlier deploy again

1. Find the last good deploy run:

   ```bash
   gh run list --workflow deploy.yml --branch main --status success
   ```

2. Run it again:

   ```bash
   gh run rerun <run-id>
   ```

The run builds the commit of the earlier run. It uploads the `index.html` of that commit.

GitHub lets you run a workflow run again for 30 days only. For an older commit, revert the commit.

### Revert the commit

1. Create a branch from `main`.
2. Revert the bad commit with `git revert`.
3. Open a pull request to `main` and merge it.

The merge starts a new deploy with the reverted code.

### Old files stay in the bucket

The deploy role does not have `s3:DeleteObject`. The workflow does not delete files from the bucket. Thus the hashed files of earlier versions stay in the bucket. A deploy adds new files and replaces files that have the same name, such as `index.html`.
