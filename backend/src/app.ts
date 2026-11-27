import express from 'express';
import type { ErrorRequestHandler } from 'express';
import { ApiError } from './errors.ts';
import { adminRoutes } from './routes/admin.ts';
import { authRoutes } from './routes/auth.ts';
import { meRoutes } from './routes/me.ts';
import { taskRoutes } from './routes/tasks.ts';

export const app = express();
app.disable('x-powered-by');
app.use(express.json({ limit: '32kb' }));

app.get('/health', (_req, res) => {
  res.json({ ok: true });
});
app.use('/auth', authRoutes);
app.use('/me', meRoutes);
app.use('/tasks', taskRoutes);
app.use('/admin', adminRoutes);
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
