import { Router } from 'express';
import type { Request } from 'express';
import { currentUser, holdAccount, requireAuth, requireRole } from '../auth.ts';
import { changeTask } from '../changeTask.ts';
import { db } from '../db.ts';
import { ApiError } from '../errors.ts';
import { roundTripKm } from '../geo.ts';
import type { Business, Prisma } from '../generated/prisma/client.ts';
import { availableAt, reach, taskersToAlert, taskPoint } from '../matching.ts';
import { notify, notifyStatus } from '../push.ts';
import { ratingsOf, type Ratings } from '../ratings.ts';
import {
  categories,
  type Category,
  chatMessage,
  message,
  newTask,
  parse,
  type Point,
  quote,
  rating,
} from '../validation.ts';

export const taskRoutes = Router();
// Admins and partners neither request nor perform tasks.
taskRoutes.use(requireAuth, requireRole('USER'));

const include = (userId: string) =>
  ({
    events: { orderBy: { id: 'asc' } },
    reports: { where: { reporterId: userId }, select: { id: true } },
    ratings: { where: { raterId: userId }, select: { stars: true } },
    business: true,
    tasker: { select: { lastLat: true, lastLng: true, lastLocatedAt: true } },
  }) satisfies Prisma.TaskInclude;

type TaskRow = Prisma.TaskGetPayload<{ include: ReturnType<typeof include> }>;

export const businessView = (b: Business) => ({
  id: b.id,
  name: b.name,
  nameAr: b.nameAr,
  branch: b.branch,
  branchAr: b.branchAr,
  lat: b.lat,
  lng: b.lng,
});

/**
 * What the app receives: no user ids, only whether *you* reported or rated it,
 * and the other person's score in the role they play here.
 */
function view(
  task: TaskRow,
  side: 'customer' | 'tasker',
  ratings: Ratings,
  offer?: { distanceKm: number | null; alert: boolean },
) {
  const otherId = side === 'customer' ? task.taskerId : task.customerId;
  const other = otherId && ratings.get(otherId);
  const tracked =
    side === 'customer' &&
    (task.status === 'ACCEPTED' || task.status === 'IN_PROGRESS') &&
    task.tasker?.lastLocatedAt;
  return {
    id: task.id,
    category: task.category,
    details: task.details,
    preferredTime: task.preferredTime,
    price: task.price,
    status: task.status,
    resultNote: task.resultNote,
    hasTasker: task.taskerId !== null,
    // Who ended it, when that was not the normal confirmation.
    closedBy:
      task.closedById === null
        ? null
        : task.closedById === task.customerId
          ? 'CUSTOMER'
          : 'ADMIN',
    reported: task.reports.length > 0,
    business: task.business && businessView(task.business),
    pickup: task.pickupLat === null ? null : { lat: task.pickupLat, lng: task.pickupLng },
    tripKm: task.distanceKm,
    distanceKm: offer?.distanceKm ?? null,
    // Within the tasker's working hours: the app may take over the screen.
    alert: offer?.alert ?? false,
    myRating: task.ratings[0]?.stars ?? null,
    otherRating: other ? (side === 'customer' ? other.asTasker : other.asCustomer) : null,
    taskerLocation: tracked
      ? { lat: task.tasker!.lastLat, lng: task.tasker!.lastLng, at: task.tasker!.lastLocatedAt }
      : null,
    history: task.events.map(({ status, at }) => ({ status, at })),
  };
}

// shortcut: returns every task each time, which the app polls every 5 seconds;
// add paging and "changed since" once histories grow. Offers are filtered by
// distance in JS; move that into PostGIS once there are many open tasks.
taskRoutes.get('/', async (req, res) => {
  const user = currentUser(req);
  const work =
    user.taskerStatus === 'APPROVED'
      ? await db.taskerApplication.findUnique({ where: { userId: user.id } })
      : null;
  const find = (where: Prisma.TaskWhereInput) =>
    db.task.findMany({ where, include: include(user.id), orderBy: { createdAt: 'desc' } });

  const [requests, open, jobs] = await Promise.all([
    find({ customerId: user.id }),
    work
      ? find({
          status: 'OFFERED',
          category: { in: work.categories },
          customerId: { not: user.id },
          declines: { none: { userId: user.id } },
        })
      : [],
    find({ taskerId: user.id }),
  ]);
  // The list respects area only; working hours decide alerts and pushes.
  const offers = open
    .map((task) => ({ task, ...reach(work!, user, taskPoint(task)) }))
    .filter((o) => o.ok)
    .sort((a, b) => (a.km ?? Infinity) - (b.km ?? Infinity));

  const ratings = await ratingsOf([
    ...requests.map((t) => t.taskerId),
    ...offers.map((o) => o.task.customerId),
    ...jobs.map((t) => t.customerId),
  ]);
  const now = new Date();
  res.json({
    requests: requests.map((t) => view(t, 'customer', ratings)),
    offers: offers.map(({ task, km }) =>
      view(task, 'tasker', ratings, {
        distanceKm: km,
        alert: availableAt(work!, task.preferredTime ?? now),
      }),
    ),
    jobs: jobs.map((t) => view(t, 'tasker', ratings)),
  });
});

/** Base price, plus 0.25 JD for every started km of the pickup's round trip. */
async function priceOf(category: Category, businessId: string | null, pickup: Point | null) {
  const business = businessId && (await db.business.findUnique({ where: { id: businessId } }));
  if (businessId && (!business || !business.categories.includes(category))) {
    throw new ApiError(400, 'UNKNOWN_BUSINESS');
  }
  const tripKm = pickup && business ? Math.round((await roundTripKm(pickup, business)) * 10) / 10 : null;
  const fils = categories[category].price * 1000 + (tripKm === null ? 0 : 250 * Math.ceil(tripKm));
  return { business: business || null, tripKm, price: fils };
}

/** The price the customer will pay, shown before they send the request. */
taskRoutes.post('/quote', async (req, res) => {
  const body = parse(quote, req.body);
  const { price, tripKm } = await priceOf(body.category, body.businessId, body.pickup);
  res.json({ price, tripKm });
});

taskRoutes.post('/', async (req, res) => {
  const { pickup, ...body } = parse(newTask, req.body);
  const user = currentUser(req);
  // Worked out again here: the app's quote is never trusted.
  const { business, tripKm, price } = await priceOf(body.category, body.businessId, pickup);
  const task = await db.$transaction(async (tx) => {
    await holdAccount(tx, user.id);
    return tx.task.create({
      data: {
        ...body,
        pickupLat: pickup?.lat ?? null,
        pickupLng: pickup?.lng ?? null,
        distanceKm: tripKm,
        customerId: user.id,
        price,
        events: { create: { status: 'OFFERED' } },
      },
      include: include(user.id),
    });
  });
  taskersToAlert({
    category: task.category,
    customerId: user.id,
    preferredTime: task.preferredTime,
    point: taskPoint({ ...task, business }),
  })
    .then((ids) => notify(ids, 'offer', { taskId: task.id }))
    .catch((error) => console.error('Matching failed', error));
  res.status(201).json(view(task, 'customer', new Map()));
});

const taskId = (req: Request) => String(req.params.id);

function assertApproved(req: Request) {
  if (currentUser(req).taskerStatus !== 'APPROVED') {
    throw new ApiError(403, 'NOT_APPROVED');
  }
}

taskRoutes.post('/:id/accept', async (req, res) => {
  assertApproved(req);
  const userId = currentUser(req).id;
  await changeTask(
    { id: taskId(req), status: 'OFFERED', customerId: { not: userId } },
    { status: 'ACCEPTED', taskerId: userId },
    { status: 'ACCEPTED' },
    'TASK_TAKEN',
    userId,
  );
  notifyStatus(taskId(req), 'ACCEPTED', 'customer');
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
  await changeTask(
    { id: taskId(req), status: 'ACCEPTED', taskerId: currentUser(req).id },
    { status: 'IN_PROGRESS' },
    { status: 'IN_PROGRESS' },
  );
  notifyStatus(taskId(req), 'IN_PROGRESS', 'customer');
  res.status(204).end();
});

taskRoutes.post('/:id/finish', async (req, res) => {
  const { text } = parse(message, req.body);
  await changeTask(
    { id: taskId(req), status: 'IN_PROGRESS', taskerId: currentUser(req).id },
    { status: 'AWAITING_CONFIRMATION', resultNote: text },
    { status: 'AWAITING_CONFIRMATION' },
  );
  notifyStatus(taskId(req), 'AWAITING_CONFIRMATION', 'customer');
  res.status(204).end();
});

taskRoutes.post('/:id/confirm', async (req, res) => {
  await changeTask(
    {
      id: taskId(req),
      status: 'AWAITING_CONFIRMATION',
      customerId: currentUser(req).id,
    },
    { status: 'COMPLETED' },
    { status: 'COMPLETED' },
  );
  notifyStatus(taskId(req), 'COMPLETED', 'tasker');
  res.status(204).end();
});

/** Customers may withdraw a request until the work starts; later, only an admin. */
taskRoutes.post('/:id/cancel', async (req, res) => {
  const userId = currentUser(req).id;
  await changeTask(
    { id: taskId(req), customerId: userId, status: { in: ['OFFERED', 'ACCEPTED'] } },
    { status: 'CANCELLED', closedById: userId },
    { status: 'CANCELLED' },
  );
  notifyStatus(taskId(req), 'CANCELLED', 'tasker');
  res.status(204).end();
});

/** The task, if the signed-in user is its customer or its tasker. */
async function ownTask(req: Request) {
  const userId = currentUser(req).id;
  const task = await db.task.findFirst({
    where: { id: taskId(req), OR: [{ customerId: userId }, { taskerId: userId }] },
  });
  if (!task) throw new ApiError(404, 'NOT_FOUND');
  return { task, userId, otherId: task.customerId === userId ? task.taskerId : task.customerId };
}

/** Either side of an accepted task can report the other, once. */
taskRoutes.post('/:id/reports', async (req, res) => {
  const { text } = parse(message, req.body);
  const { task, userId, otherId } = await ownTask(req);
  if (!otherId) throw new ApiError(404, 'NOT_FOUND');
  const key = { taskId: task.id, reporterId: userId };
  if (await db.report.findUnique({ where: { taskId_reporterId: key } })) {
    throw new ApiError(409, 'ALREADY_REPORTED');
  }
  await db.report.create({ data: { ...key, reportedId: otherId, reason: text } });
  res.status(201).end();
});

/** Each side rates the other once, after completion. */
taskRoutes.post('/:id/rating', async (req, res) => {
  const { stars } = parse(rating, req.body);
  const { task, userId, otherId } = await ownTask(req);
  if (task.status !== 'COMPLETED' || !otherId) throw new ApiError(409, 'TASK_CHANGED');
  const key = { taskId: task.id, raterId: userId };
  if (await db.rating.findUnique({ where: { taskId_raterId: key } })) {
    throw new ApiError(409, 'ALREADY_RATED');
  }
  await db.rating.create({
    data: { ...key, rateeId: otherId, ofTasker: otherId === task.taskerId, stars },
  });
  res.status(201).end();
});

/** Chat stays readable forever, and open while the task is under way. */
const CHAT_OPEN = ['ACCEPTED', 'IN_PROGRESS', 'AWAITING_CONFIRMATION'];

export const messageFields = {
  id: true,
  senderId: true,
  text: true,
  imageId: true,
  at: true,
} satisfies Prisma.MessageSelect;

taskRoutes.get('/:id/messages', async (req, res) => {
  const { task, userId } = await ownTask(req);
  const messages = await db.message.findMany({
    where: { taskId: task.id },
    select: messageFields,
    orderBy: { id: 'asc' },
  });
  res.json(
    messages.map(({ senderId, ...m }) => ({ ...m, mine: senderId === userId })),
  );
});

taskRoutes.post('/:id/messages', async (req, res) => {
  const body = parse(chatMessage, req.body);
  const { task, userId, otherId } = await ownTask(req);
  if (!CHAT_OPEN.includes(task.status)) throw new ApiError(409, 'CHAT_CLOSED');
  if (body.imageId) {
    const image = await db.image.findFirst({
      where: { id: body.imageId, ownerId: userId, message: null },
    });
    if (!image) throw new ApiError(400, 'INVALID_IMAGE');
  }
  await db.message.create({
    data: { taskId: task.id, senderId: userId, text: body.text || null, imageId: body.imageId },
  });
  notify([otherId], 'message', { taskId: task.id }, body.text || undefined);
  res.status(201).end();
});
