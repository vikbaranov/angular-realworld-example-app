# How the app works

The app is a single-page application (SPA). The browser loads the app as static files. The app then calls the backend API.

## The app calls the API on the same origin

All API requests go to `/api` on the origin that serves the app. The app does not contain a backend URL.

`src/app/core/interceptors/api.interceptor.ts` adds the `/api` prefix to the URL of each HTTP request. For example, a request to `/articles` goes to `/api/articles`.

The app uses three HTTP interceptors, in this order:

| Interceptor        | Function                                                                                         |
| ------------------ | ------------------------------------------------------------------------------------------------ |
| `apiInterceptor`   | Adds the `/api` prefix to the URL.                                                               |
| `tokenInterceptor` | Adds the `Authorization: Token <jwt>` header when the user has a token.                          |
| `errorInterceptor` | Normalizes errors. On a 401 response, it deletes the token and the user state (not for `/user`). |

Because the API is on the same origin, the browser does not send CORS requests. The same build works in all environments.

## Locally, nginx sends `/api` to the backend

The `web` image contains nginx and the built app. `nginx.conf` has three rules:

| Path                                                       | Result                                                     |
| ---------------------------------------------------------- | ---------------------------------------------------------- |
| `/api/...`                                                 | nginx sends the request to `http://api:8080`.              |
| A path that ends in a static file extension, such as `.js` | nginx returns the file, or 404.                            |
| All other paths, such as `/profile/john.doe`               | nginx returns `index.html` with `Cache-Control: no-cache`. |

The last rule lets the browser open any app URL directly. The Angular router then shows the correct page.

The Angular dev server (`bun run start`) uses `proxy.conf.json`. It sends `/api` to `http://localhost:8080`.

## In AWS, CloudFront sends `/api` to the backend

In AWS, one CloudFront distribution serves the app and the API on one domain:

| Path            | Origin                                 |
| --------------- | -------------------------------------- |
| `/api/*`        | The backend Application Load Balancer. |
| All other paths | The S3 bucket with the built app.      |

A CloudFront Function gives the SPA fallback. It uses the same rule as nginx: a path without a static file extension gets `index.html`. The infra repository owns the distribution and the function, in the layer `50-edge`.

This repository only uploads files to the bucket. For the upload steps, see [Deploy the app](../how-to/deploy.md).

## Cache policy

The production build adds a content hash to the names of the JavaScript and CSS files. A changed file gets a new name. Thus the deploy marks the files as immutable:

| File         | `Cache-Control`                     |
| ------------ | ----------------------------------- |
| `index.html` | `no-cache`                          |
| Other files  | `public,max-age=31536000,immutable` |

The browser checks `index.html` on each load. `index.html` refers to the hashed files of the current version.

## The app is zoneless

The app does not use `zone.js`. `src/app/app.config.ts` calls `provideZonelessChangeDetection()`, and `angular.json` has no polyfills. Signals, template events, and the `async` pipe start change detection.
