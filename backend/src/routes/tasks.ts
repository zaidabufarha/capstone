import { Router } from 'express';
import type { Request } from 'express';
import { currentUser, requireAuth, requireRole } from '../auth.ts';
import { db } from '../db.ts';
import { ApiError } from '../errors.ts';
import type { Prisma, TaskStatus } from '../generated/prisma/client.ts';
import { categories, message, newTask, parse } from '../validation.ts';

export const taskRoutes = Router();
// Admins and partners neither request nor perform tasks.
taskRoutes.use(requireAuth, requireRole('USER'));

const include = (userId: string) =>
  ({
    events: { orderBy: { id: 'asc' } },
    reports: { where: { reporterId: userId }, select: { id: true } },
  }) satisfies Prisma.TaskInclude;

type TaskRow = Prisma.TaskGetPayload<{ include: ReturnType<typeof include> }>;

/** What the app receives: no user ids, and only whether *you* reported it. */
const view = (task: TaskRow) => ({
  id: task.id,
  category: task.category,
  details: task.details,
  preferredTime: task.preferredTime,
  price: task.price,
  status: task.status,
  resultNote: task.resultNote,
  hasTasker: task.taskerId !== null,
  reported: task.reports.length > 0,
  history: task.events.map(({ status, update, at }) => ({ status, update, at })),
});

// shortcut: returns every task each time, which the app polls every 5 seconds;
// add paging and "changed since" once histories grow.
taskRoutes.get('/', async (req, res) => {
  const user = currentUser(req);
  const list = async (where: Prisma.TaskWhereInput) =>
    (
      await db.task.findMany({
        where,
        include: include(user.id),
        orderBy: { createdAt: 'desc' },
      })
    ).map(view);

  const [requests, offers, jobs] = await Promise.all([
    list({ customerId: user.id }),
    user.taskerStatus === 'APPROVED'
      ? list({
          status: 'OFFERED',
          customerId: { not: user.id },
          declines: { none: { userId: user.id } },
        })
      : [],
    list({ taskerId: user.id }),
  ]);
  res.json({ requests, offers, jobs });
});

taskRoutes.post('/', async (req, res) => {
  const body = parse(newTask, req.body);
  const user = currentUser(req);
  const task = await db.task.create({
    data: {
      ...body,
      customerId: user.id,
      price: categories[body.category].price,
      events: { create: { status: 'OFFERED' } },
    },
    include: include(user.id),
  });
  res.status(201).json(view(task));
});

const taskId = (req: Request) => String(req.params.id);

function assertApproved(req: Request) {
  if (currentUser(req).taskerStatus !== 'APPROVED') {
    throw new ApiError(403, 'NOT_APPROVED');
  }
}

/**
 * Changes a task only if it still matches `where`, in a single statement, so two
 * people (or two taps) can never both succeed. Also records the timeline entry.
 */
async function change(
  where: Prisma.TaskWhereUniqueInput,
  data: Prisma.TaskUncheckedUpdateManyInput,
  event: { status: TaskStatus; update?: string },
  conflict = 'TASK_CHANGED',
) {
  await db.$transaction(async (tx) => {
    const { count } = await tx.task.updateMany({ where, data });
    if (count === 0) throw new ApiError(409, conflict);
    await tx.taskEvent.create({ data: { ...event, taskId: where.id! } });
  });
}

taskRoutes.post('/:id/accept', async (req, res) => {
  assertApproved(req);
  const userId = currentUser(req).id;
  await change(
    { id: taskId(req), status: 'OFFERED', customerId: { not: userId } },
    { status: 'ACCEPTED', taskerId: userId },
    { status: 'ACCEPTED' },
    'TASK_TAKEN',
  );
  res.status(204).end();
});

taskRoutes.post('/:id/decline', async (req, res) => {
  assertApproved(req);
  const key = { taskId: taskId(req), userId: currentUser(req).id };
  const open = await db.task.count({ where: { id: key.taskId, status: 'OFFERED' } });
  // Declining something already gone changes nothing, which is what was wanted.
  if (open) {
    await db.taskDecline.upsert({
      where: { taskId_userId: key },
      create: key,
      update: {},
    });
  }
  res.status(204).end();
});

taskRoutes.post('/:id/start', async (req, res) => {
  await change(
    { id: taskId(req), status: 'ACCEPTED', taskerId: currentUser(req).id },
    { status: 'IN_PROGRESS' },
    { status: 'IN_PROGRESS' },
  );
  res.status(204).end();
});

taskRoutes.post('/:id/updates', async (req, res) => {
  const { text } = parse(message, req.body);
  await change(
    { id: taskId(req), status: 'IN_PROGRESS', taskerId: currentUser(req).id },
    // Writing the same status locks the row against a simultaneous "done".
    { status: 'IN_PROGRESS' },
    { status: 'IN_PROGRESS', update: text },
  );
  res.status(204).end();
});

taskRoutes.post('/:id/finish', async (req, res) => {
  const { text } = parse(message, req.body);
  await change(
    { id: taskId(req), status: 'IN_PROGRESS', taskerId: currentUser(req).id },
    { status: 'AWAITING_CONFIRMATION', resultNote: text },
    { status: 'AWAITING_CONFIRMATION' },
  );
  res.status(204).end();
});

taskRoutes.post('/:id/confirm', async (req, res) => {
  await change(
    {
      id: taskId(req),
      status: 'AWAITING_CONFIRMATION',
      customerId: currentUser(req).id,
    },
    { status: 'COMPLETED' },
    { status: 'COMPLETED' },
  );
  res.status(204).end();
});

/** Either side of an accepted task can report the other, once. */
taskRoutes.post('/:id/reports', async (req, res) => {
  const { text } = parse(message, req.body);
  const userId = currentUser(req).id;
  const task = await db.task.findFirst({
    where: {
      id: taskId(req),
      taskerId: { not: null },
      OR: [{ customerId: userId }, { taskerId: userId }],
    },
  });
  if (!task) throw new ApiError(404, 'NOT_FOUND');
  const key = { taskId: task.id, reporterId: userId };
  if (await db.report.findUnique({ where: { taskId_reporterId: key } })) {
    throw new ApiError(409, 'ALREADY_REPORTED');
  }
  await db.report.create({
    data: {
      ...key,
      reportedId: task.customerId === userId ? task.taskerId! : task.customerId,
      reason: text,
    },
  });
  res.status(201).end();
});
