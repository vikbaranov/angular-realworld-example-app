# Run the app locally

In this tutorial, you start the app and the backend in docker compose. Then you use the app in the browser.

## Before you start

Install these tools:

- Git.
- [Bun](https://bun.sh/docs/installation). CI uses Bun 1.3.13.
- Docker with the Compose plugin.

Docker must have network access. Compose builds the backend from its GitHub repository.

## Steps

1. Clone the repository:

   ```bash
   git clone https://github.com/vikbaranov/angular-realworld-example-app.git
   ```

2. Go to the repository directory:

   ```bash
   cd angular-realworld-example-app
   ```

3. Get the `realworld` submodule and install the dependencies:

   ```bash
   bun run setup
   ```

4. Build and start the app, the backend, and the database:

   ```bash
   make up
   ```

   The command returns when the `web` service is healthy.

5. Open <http://localhost:8000> in the browser.

6. Click **Sign up** and create a user.

7. Click **New Article** and publish an article.

   The article shows on the home page in **Global Feed**.

## Stop the app

1. Stop and remove the containers:

   ```bash
   make down
   ```

   The database data stays in the `postgres-data` volume.

2. To also delete the database data, remove the volume:

   ```bash
   docker compose down -v
   ```

## What you started

`make up` starts four compose services:

| Service      | Function                                                                            |
| ------------ | ----------------------------------------------------------------------------------- |
| `web`        | nginx with the built app. It listens on `127.0.0.1:8000` and sends `/api` to `api`. |
| `api`        | The Go backend. Compose builds it from a pinned commit of its GitHub repository.    |
| `migrations` | Applies the database migrations one time, before `api` starts.                      |
| `postgres`   | The PostgreSQL database.                                                            |

To use a different port, set `WEB_PORT`. For example: `WEB_PORT=9000 make up`.

## Next steps

- [How the app works](../explanation/how-it-works.md)
- [Run the tests](../how-to/run-tests.md)
