import express from 'express';
import type { ErrorRequestHandler } from 'express';
import { ApiError } from './errors.ts';
import { adminRoutes } from './routes/admin.ts';
import { authRoutes } from './routes/auth.ts';
import { imageRoutes } from './routes/images.ts';
import { meRoutes } from './routes/me.ts';
import { placeRoutes } from './routes/places.ts';
import { taskRoutes } from './routes/tasks.ts';

export const app = express();
app.disable('x-powered-by');
// PostgreSQL cannot store null characters, so refuse them before they reach it.
app.use(
  express.json({
    limit: '32kb',
    reviver: (_key, value) => {
      if (typeof value === 'string' && value.includes('\0')) throw new SyntaxError();
      return value;
    },
  }),
);
app.use((req, _res, next) => {
  if (req.path.includes('%00')) throw new ApiError(400, 'INVALID_INPUT');
  next();
});

app.get('/health', (_req, res) => {
  res.json({ ok: true });
});
app.use('/auth', authRoutes);
app.use('/me', meRoutes);
app.use('/tasks', taskRoutes);
app.use('/admin', adminRoutes);
app.use('/images', imageRoutes);
app.use('/places', placeRoutes);
app.use(() => {
  throw new ApiError(404, 'NOT_FOUND');
});

const handleError: ErrorRequestHandler = (error, _req, res, _next) => {
  if (error instanceof ApiError) {
    res.status(error.status).json({ error: error.code });
    return;
  }
  // Two requests raced: unique value taken, or a transaction was rolled back.
  if (error?.code === 'P2002' || error?.code === 'P2034') {
    res.status(409).json({ error: 'TRY_AGAIN' });
    return;
  }
  // Body parser errors carry their own 4xx status.
  if (error?.status >= 400 && error.status < 500) {
    res.status(error.status).json({ error: 'INVALID_INPUT' });
    return;
  }
  console.error(error);
  res.status(500).json({ error: 'SERVER_ERROR' });
};
app.use(handleError);
