import { Router } from 'express';
import { currentUser, requireAuth, requireRole } from '../auth.ts';
import { changeTask } from '../changeTask.ts';
import { db } from '../db.ts';
import { ApiError } from '../errors.ts';
import type { Prisma } from '../generated/prisma/client.ts';
import { notify, notifyStatus } from '../push.ts';
import { ratingsOf, type Ratings } from '../ratings.ts';
import { businessView, messageFields } from './tasks.ts';

export const adminRoutes = Router();
adminRoutes.use(requireAuth, requireRole('ADMIN'));

adminRoutes.get('/applications', async (_req, res) => {
  const pending = await db.taskerApplication.findMany({
    where: { user: { taskerStatus: 'PENDING' } },
    include: { user: { select: { name: true, phone: true } } },
    orderBy: { submittedAt: 'asc' },
  });
  const ratings = await ratingsOf(pending.map((a) => a.userId));
  res.json(
    pending.map(({ homeLat, homeLng, ...a }) => ({
      ...a,
      home: homeLat === null || homeLng === null ? null : { lat: homeLat, lng: homeLng },
      // As a customer, the only role they have had so far.
      rating: ratings.get(a.userId)!.asCustomer,
    })),
  );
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
    notify([String(req.params.userId)], taskerStatus);
    res.status(204).end();
  });
}

const person = {
  select: { id: true, name: true, phone: true, formerPhone: true, deletedAt: true },
} satisfies Prisma.UserDefaultArgs;

/**
 * A deleted account's number is null when it was erased. `as` picks which of
 * their scores to show: the role they play in the task at hand.
 */
const showPerson = (
  user: Prisma.UserGetPayload<typeof person>,
  ratings: Ratings,
  as: 'asCustomer' | 'asTasker',
) => ({
  name: user.name,
  phone: user.deletedAt ? user.formerPhone : user.phone,
  deleted: user.deletedAt !== null,
  rating: ratings.get(user.id)?.[as] ?? null,
});

const taskFields = {
  id: true,
  category: true,
  details: true,
  status: true,
  price: true,
  preferredTime: true,
  resultNote: true,
  pickupLat: true,
  pickupLng: true,
  distanceKm: true,
  business: true,
  ratings: { select: { ofTasker: true, stars: true } },
  customer: person,
  tasker: person,
  closedBy: person,
  events: {
    select: { status: true, at: true },
    orderBy: { id: 'asc' },
  },
} satisfies Prisma.TaskSelect;

type TaskRow = Prisma.TaskGetPayload<{ select: typeof taskFields }>;

const peopleOf = (task: TaskRow) => [task.customer.id, task.tasker?.id ?? null];

const showTask = (
  { pickupLat, pickupLng, distanceKm, business, ratings: given, ...task }: TaskRow,
  ratings: Ratings,
) => ({
  ...task,
  business: business && businessView(business),
  pickup: pickupLat === null ? null : { lat: pickupLat, lng: pickupLng },
  tripKm: distanceKm,
  // Stars each side gave the other for this task.
  starsForTasker: given.find((r) => r.ofTasker)?.stars ?? null,
  starsForCustomer: given.find((r) => !r.ofTasker)?.stars ?? null,
  customer: showPerson(task.customer, ratings, 'asCustomer'),
  tasker: task.tasker && showPerson(task.tasker, ratings, 'asTasker'),
  closedBy: task.closedBy && showPerson(task.closedBy, ratings, 'asCustomer'),
});

// shortcut: this and /reports return everything with timelines, which the app
// polls every 5 seconds; page them and load details separately once they pile up.
adminRoutes.get('/tasks', async (_req, res) => {
  const tasks = await db.task.findMany({
    select: taskFields,
    orderBy: { createdAt: 'desc' },
  });
  const ratings = await ratingsOf(tasks.flatMap(peopleOf));
  res.json(tasks.map((t) => showTask(t, ratings)));
});

/** The chat between a task's customer and tasker, read-only. */
adminRoutes.get('/tasks/:id/messages', async (req, res) => {
  const task = await db.task.findUnique({
    where: { id: String(req.params.id) },
    select: { customerId: true },
  });
  if (!task) throw new ApiError(404, 'NOT_FOUND');
  const messages = await db.message.findMany({
    where: { taskId: String(req.params.id) },
    select: messageFields,
    orderBy: { id: 'asc' },
  });
  res.json(
    messages.map(({ senderId, ...m }) => ({ ...m, fromCustomer: senderId === task.customerId })),
  );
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
    notifyStatus(String(req.params.id), status, 'both');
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
  const ratings = await ratingsOf(reports.flatMap((r) => peopleOf(r.task)));
  // A reporter's score is shown in the role they played in that task.
  const role = (id: string, task: TaskRow) =>
    id === task.customer.id ? 'asCustomer' : 'asTasker';
  res.json(
    reports.map((report) => ({
      ...report,
      reporter: showPerson(report.reporter, ratings, role(report.reporterId, report.task)),
      reported: showPerson(report.reported, ratings, role(report.reportedId, report.task)),
      resolvedBy: report.resolvedBy && showPerson(report.resolvedBy, ratings, 'asCustomer'),
      task: showTask(report.task, ratings),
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
