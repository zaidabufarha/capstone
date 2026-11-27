import { Router } from 'express';
import { currentUser, requireAuth, requireRole } from '../auth.ts';
import { changeTask } from '../changeTask.ts';
import { db } from '../db.ts';
import { ApiError } from '../errors.ts';
import type { Prisma } from '../generated/prisma/client.ts';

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

const person = {
  select: { name: true, phone: true, formerPhone: true, deletedAt: true },
} satisfies Prisma.UserDefaultArgs;

/** A deleted account's number is null when it was erased. */
const showPerson = (user: Prisma.UserGetPayload<typeof person>) => ({
  name: user.name,
  phone: user.deletedAt ? user.formerPhone : user.phone,
  deleted: user.deletedAt !== null,
});

const taskFields = {
  id: true,
  category: true,
  details: true,
  status: true,
  price: true,
  preferredTime: true,
  resultNote: true,
  customer: person,
  tasker: person,
  closedBy: person,
  events: {
    select: { status: true, update: true, at: true },
    orderBy: { id: 'asc' },
  },
} satisfies Prisma.TaskSelect;

const showTask = (task: Prisma.TaskGetPayload<{ select: typeof taskFields }>) => ({
  ...task,
  customer: showPerson(task.customer),
  tasker: task.tasker && showPerson(task.tasker),
  closedBy: task.closedBy && showPerson(task.closedBy),
});

// shortcut: this and /reports return everything with timelines, which the app
// polls every 5 seconds; page them and load details separately once they pile up.
adminRoutes.get('/tasks', async (_req, res) => {
  const tasks = await db.task.findMany({
    select: taskFields,
    orderBy: { createdAt: 'desc' },
  });
  res.json(tasks.map(showTask));
});

for (const [action, from, status] of [
  ['cancel', ['OFFERED', 'ACCEPTED', 'IN_PROGRESS', 'AWAITING_CONFIRMATION'], 'CANCELLED'],
  // For a customer who never confirms finished work.
  ['complete', ['AWAITING_CONFIRMATION'], 'COMPLETED'],
] as const) {
  adminRoutes.post(`/tasks/:id/${action}`, async (req, res) => {
    await changeTask(
      { id: String(req.params.id), status: { in: [...from] } },
      { status, closedById: currentUser(req).id },
      { status },
    );
    res.status(204).end();
  });
}

adminRoutes.get('/reports', async (_req, res) => {
  const reports = await db.report.findMany({
    include: {
      reporter: person,
      reported: person,
      resolvedBy: person,
      task: { select: taskFields },
    },
    // Open ones first, oldest first; then resolved ones, latest first.
    orderBy: [
      { resolvedAt: { sort: 'desc', nulls: 'first' } },
      { createdAt: 'asc' },
    ],
  });
  res.json(
    reports.map((report) => ({
      ...report,
      reporter: showPerson(report.reporter),
      reported: showPerson(report.reported),
      resolvedBy: report.resolvedBy && showPerson(report.resolvedBy),
      task: showTask(report.task),
    })),
  );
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
