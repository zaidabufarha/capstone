import { Router } from 'express';
import { currentUser, requireAuth, requireRole } from '../auth.ts';
import { db } from '../db.ts';
import { ApiError } from '../errors.ts';

export const adminRoutes = Router();
adminRoutes.use(requireAuth, requireRole('ADMIN'));

adminRoutes.get('/applications', async (_req, res) => {
  const pending = await db.taskerApplication.findMany({
    where: { user: { taskerStatus: 'PENDING' } },
    include: { user: { select: { name: true, phone: true } } },
    orderBy: { submittedAt: 'asc' },
  });
  res.json(pending);
});

for (const [action, taskerStatus] of [
  ['approve', 'APPROVED'],
  ['reject', 'REJECTED'],
] as const) {
  adminRoutes.post(`/applications/:userId/${action}`, async (req, res) => {
    // Only a pending application can be decided, so two admins cannot conflict.
    const { count } = await db.user.updateMany({
      where: { id: String(req.params.userId), taskerStatus: 'PENDING' },
      data: { taskerStatus },
    });
    if (count === 0) throw new ApiError(409, 'ALREADY_DECIDED');
    res.status(204).end();
  });
}

adminRoutes.get('/reports', async (_req, res) => {
  const person = { select: { name: true, phone: true } };
  const open = await db.report.findMany({
    where: { status: 'OPEN' },
    include: {
      reporter: person,
      reported: person,
      task: { select: { category: true, details: true, status: true } },
    },
    orderBy: { createdAt: 'asc' },
  });
  res.json(open);
});

adminRoutes.post('/reports/:id/resolve', async (req, res) => {
  const { count } = await db.report.updateMany({
    where: { id: String(req.params.id), status: 'OPEN' },
    data: {
      status: 'RESOLVED',
      resolvedById: currentUser(req).id,
      resolvedAt: new Date(),
    },
  });
  if (count === 0) throw new ApiError(409, 'ALREADY_DECIDED');
  res.status(204).end();
});
