import express, { Router } from 'express';
import { currentUser, requireAuth } from '../auth.ts';
import { db } from '../db.ts';
import { ApiError } from '../errors.ts';

export const imageRoutes = Router();
imageRoutes.use(requireAuth);

const jpeg = Buffer.from([0xff, 0xd8, 0xff]);
const png = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);

/**
 * Stores a photo and returns its id, which an application or chat message then
 * points at. The app shrinks photos first, so 2 MB is plenty.
 * shortcut: photos never attached to anything are kept; delete old unattached
 * ones on a schedule if uploads are ever abused.
 */
imageRoutes.post(
  '/',
  express.raw({ type: ['image/jpeg', 'image/png'], limit: '2mb' }),
  async (req, res) => {
    const data: unknown = req.body;
    // Checks the bytes, not the header, which the sender controls.
    const mime =
      Buffer.isBuffer(data) && data.subarray(0, 3).equals(jpeg)
        ? 'image/jpeg'
        : Buffer.isBuffer(data) && data.subarray(0, 8).equals(png)
          ? 'image/png'
          : null;
    if (!mime) throw new ApiError(400, 'INVALID_IMAGE');
    const image = await db.image.create({
      data: { ownerId: currentUser(req).id, mime, data: new Uint8Array(data as Buffer) },
      select: { id: true },
    });
    res.status(201).json(image);
  },
);

/** Visible to its uploader, admins, and both people of the chat it was sent in. */
imageRoutes.get('/:id', async (req, res) => {
  const user = currentUser(req);
  const image = await db.image.findUnique({
    where: { id: String(req.params.id) },
    include: { message: { select: { task: { select: { customerId: true, taskerId: true } } } } },
  });
  const task = image?.message?.task;
  const allowed =
    image &&
    (user.role === 'ADMIN' ||
      image.ownerId === user.id ||
      (task && (task.customerId === user.id || task.taskerId === user.id)));
  if (!allowed) throw new ApiError(404, 'NOT_FOUND');
  res
    .set('cache-control', 'private, max-age=86400')
    .type(image.mime)
    .send(Buffer.from(image.data));
});
