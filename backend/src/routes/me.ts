import { Router } from 'express';
import { z } from 'zod';
import {
  currentUser,
  hashPassword,
  holdAccount,
  requireAuth,
  verifyPassword,
} from '../auth.ts';
import { account } from '../account.ts';
import { db } from '../db.ts';
import { ApiError } from '../errors.ts';
import {
  application,
  name,
  parse,
  password,
  point,
  workSettings,
} from '../validation.ts';

export const meRoutes = Router();
meRoutes.use(requireAuth);

meRoutes.get('/', async (req, res) => {
  res.json(await account(currentUser(req)));
});

meRoutes.patch('/', async (req, res) => {
  const body = parse(z.object({ name }), req.body);
  const user = await db.user.update({
    where: { id: currentUser(req).id },
    data: body,
  });
  res.json(await account(user));
});

async function assertPassword(value: string, stored: string) {
  // 400, not 401: a typo here must not sign the user out.
  if (!(await verifyPassword(value, stored))) {
    throw new ApiError(400, 'WRONG_PASSWORD');
  }
}

meRoutes.put('/password', async (req, res) => {
  const body = parse(
    z.object({ currentPassword: z.string().max(128), newPassword: password }),
    req.body,
  );
  const user = currentUser(req);
  await assertPassword(body.currentPassword, user.passwordHash);
  await db.$transaction([
    db.user.update({
      where: { id: user.id },
      data: { passwordHash: await hashPassword(body.newPassword) },
    }),
    // Signs out every other device.
    db.session.deleteMany({
      where: { userId: user.id, tokenHash: { not: req.auth!.tokenHash } },
    }),
  ]);
  res.status(204).end();
});

/**
 * Closes the account. If it ever shared an accepted task, the name, number and
 * task records are kept for admins in case of a dispute; otherwise they are erased.
 */
meRoutes.delete('/', async (req, res) => {
  const body = parse(z.object({ password: z.string().max(128) }), req.body);
  const user = currentUser(req);
  if (user.role === 'ADMIN') throw new ApiError(403, 'ADMIN_CANNOT_DELETE');
  await assertPassword(body.password, user.passwordHash);

  await db.$transaction(
    async (tx) => {
      const active = await tx.task.count({
        where: {
          OR: [{ customerId: user.id }, { taskerId: user.id }],
          status: { in: ['ACCEPTED', 'IN_PROGRESS', 'AWAITING_CONFIRMATION'] },
        },
      });
      if (active > 0) throw new ApiError(409, 'ACTIVE_TASKS');

      const shared = await tx.task.count({
        where: {
          OR: [{ customerId: user.id, taskerId: { not: null } }, { taskerId: user.id }],
        },
      });
      const keep = shared > 0;

      // Open requests disappear. With nothing to keep, so does every request,
      // since none of them was ever accepted.
      await tx.task.deleteMany({
        where: { customerId: user.id, ...(keep && { status: 'OFFERED' }) },
      });

      await tx.session.deleteMany({ where: { userId: user.id } });
      // The tasker application and its ID photos are kept for disputes.
      await tx.taskDecline.deleteMany({ where: { userId: user.id } });
      await tx.user.update({
        where: { id: user.id },
        data: {
          // Frees the number, so it can register again as a separate account.
          phone: `deleted:${user.id}`,
          ...(keep ? { formerPhone: user.phone } : { name: 'Deleted user' }),
          passwordHash: '',
          taskerStatus: 'NOT_APPLIED',
          lastLat: null,
          lastLng: null,
          lastLocatedAt: null,
          deletedAt: new Date(),
        },
      });
    },
    // Stops a task being accepted between the check and the deletion.
    { isolationLevel: 'Serializable' },
  );
  res.status(204).end();
});

/** The database columns for a tasker's work settings. */
const workColumns = ({ home, ...rest }: ReturnType<typeof workSettings.parse>) => ({
  ...rest,
  homeLat: home?.lat ?? null,
  homeLng: home?.lng ?? null,
});

/** A first application, or a new one after a rejection, with ID photos. */
meRoutes.put('/application', async (req, res) => {
  const user = currentUser(req);
  if (user.role !== 'USER') throw new ApiError(403, 'FORBIDDEN');
  if (user.taskerStatus === 'APPROVED') throw new ApiError(409, 'ALREADY_APPROVED');
  const { idFrontId, idBackId, selfieId, ...work } = parse(application, req.body);
  const photos = { idFrontId, idBackId, selfieId };
  const ids = Object.values(photos);
  const owned = await db.image.count({
    where: { id: { in: ids }, ownerId: user.id, message: null },
  });
  if (new Set(ids).size !== 3 || owned !== 3) throw new ApiError(400, 'INVALID_IMAGE');
  const data = { ...workColumns(work), ...photos };
  const updated = await db.$transaction(async (tx) => {
    await holdAccount(tx, user.id);
    await tx.taskerApplication.upsert({
      where: { userId: user.id },
      create: { ...data, userId: user.id },
      update: { ...data, submittedAt: new Date() },
    });
    return tx.user.update({ where: { id: user.id }, data: { taskerStatus: 'PENDING' } });
  });
  res.json(await account(updated));
});

/** An approved tasker's days, hours, categories and area; applies at once. */
meRoutes.patch('/application', async (req, res) => {
  const work = parse(workSettings, req.body);
  const user = currentUser(req);
  const { count } = await db.taskerApplication.updateMany({
    where: { userId: user.id, user: { taskerStatus: 'APPROVED' } },
    data: workColumns(work),
  });
  if (count === 0) throw new ApiError(403, 'NOT_APPROVED');
  res.json(await account(user));
});

/** Where the phone is: for live tracking during a task, and "match where I am". */
meRoutes.put('/location', async (req, res) => {
  const { lat, lng } = parse(point, req.body);
  await db.user.update({
    where: { id: currentUser(req).id },
    data: { lastLat: lat, lastLng: lng, lastLocatedAt: new Date() },
  });
  res.status(204).end();
});

/** Registers this phone for push notifications until this session ends. */
meRoutes.put('/device', async (req, res) => {
  const body = parse(
    z.object({ token: z.string().min(1).max(4096), language: z.enum(['en', 'ar']) }),
    req.body,
  );
  const sessionHash = req.auth!.tokenHash;
  await db.deviceToken.upsert({
    where: { token: body.token },
    create: { ...body, sessionHash },
    update: { sessionHash, language: body.language },
  });
  res.status(204).end();
});
