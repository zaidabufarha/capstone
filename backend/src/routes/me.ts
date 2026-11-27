import { Router } from 'express';
import { z } from 'zod';
import {
  currentUser,
  hashPassword,
  publicUser,
  requireAuth,
  verifyPassword,
} from '../auth.ts';
import { db } from '../db.ts';
import { ApiError } from '../errors.ts';
import { Prisma } from '../generated/prisma/client.ts';
import { application, name, parse, password } from '../validation.ts';

export const meRoutes = Router();
meRoutes.use(requireAuth);

meRoutes.get('/', (req, res) => {
  res.json(publicUser(currentUser(req)));
});

meRoutes.patch('/', async (req, res) => {
  const body = parse(z.object({ name }), req.body);
  const user = await db.user.update({
    where: { id: currentUser(req).id },
    data: body,
  });
  res.json(publicUser(user));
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

/** Erases personal details but keeps finished tasks and reports for admins. */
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

      // Nobody has taken these yet, so they simply disappear.
      await tx.task.deleteMany({ where: { customerId: user.id, status: 'OFFERED' } });

      for (const task of await tx.task.findMany({ where: { customerId: user.id } })) {
        const { pickupAddress, notes, ...details } = task.details as Prisma.JsonObject;
        await tx.task.update({ where: { id: task.id }, data: { details } });
      }

      await tx.session.deleteMany({ where: { userId: user.id } });
      await tx.taskerApplication.deleteMany({ where: { userId: user.id } });
      await tx.taskDecline.deleteMany({ where: { userId: user.id } });
      await tx.user.update({
        where: { id: user.id },
        data: {
          name: 'Deleted user',
          phone: `deleted:${user.id}`,
          passwordHash: '',
          taskerStatus: 'NOT_APPLIED',
          deletedAt: new Date(),
        },
      });
    },
    // Stops a task being accepted between the check and the deletion.
    { isolationLevel: 'Serializable' },
  );
  res.status(204).end();
});

meRoutes.put('/application', async (req, res) => {
  const body = parse(application, req.body);
  const user = currentUser(req);
  if (user.role !== 'USER') throw new ApiError(403, 'FORBIDDEN');
  if (user.taskerStatus === 'APPROVED') throw new ApiError(409, 'ALREADY_APPROVED');
  const [, updated] = await db.$transaction([
    db.taskerApplication.upsert({
      where: { userId: user.id },
      create: { ...body, userId: user.id },
      update: { ...body, submittedAt: new Date() },
    }),
    db.user.update({ where: { id: user.id }, data: { taskerStatus: 'PENDING' } }),
  ]);
  res.json(publicUser(updated));
});
