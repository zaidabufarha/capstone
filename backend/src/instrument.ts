// Loaded with `node --import` so Sentry can hook Express before it is imported.
import * as Sentry from '@sentry/node';

if (process.env.SENTRY_DSN) {
  Sentry.init({
    dsn: process.env.SENTRY_DSN,
    // Render sets RENDER on its machines; everything else is a dev run.
    environment: process.env.RENDER ? 'production' : 'development',
    release: process.env.RENDER_GIT_COMMIT,
    tracesSampleRate: process.env.RENDER ? 0.1 : 1.0,
    integrations: [
      Sentry.expressIntegration({
        // 4xx are the caller's mistake; P2002/P2034 are races answered with 409.
        shouldHandleError: (error) =>
          !(Number(error.status) < 500) &&
          !['P2002', 'P2034'].includes((error as { code?: string }).code ?? ''),
      }),
    ],
  });
}
