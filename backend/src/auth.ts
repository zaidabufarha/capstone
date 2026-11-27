import { createHash, randomBytes, scrypt, timingSafeEqual } from 'node:crypto';
import { promisify } from 'node:util';
import type { Request, RequestHandler } from 'express';
import { db } from './db.ts';
import { ApiError } from './errors.ts';
import type { Prisma, Role, User } from './generated/prisma/client.ts';

const derive = promisify(scrypt) as (
  password: string,
  salt: Buffer,
  length: number,
) => Promise<Buffer>;

export async function hashPassword(password: string) {
  const salt = randomBytes(16);
  const hash = await derive(password, salt, 64);
  return `${salt.toString('hex')}:${hash.toString('hex')}`;
}

export async function verifyPassword(password: string, stored: string) {
  const [salt, hash] = stored.split(':');
  if (!salt || !hash) return false;
  const actual = await derive(password, Buffer.from(salt, 'hex'), 64);
  return timingSafeEqual(actual, Buffer.from(hash, 'hex'));
}

const hashToken = (token: string) => createHash('sha256').update(token).digest('hex');
const SESSION_DAYS = 90;

export async function createSession(userId: string) {
  const token = randomBytes(32).toString('base64url');
  await db.session.create({
    data: {
      tokenHash: hashToken(token),
      userId,
      expiresAt: new Date(Date.now() + SESSION_DAYS * 86_400_000),
    },
  });
  return token;
}

export const endSession = (tokenHash: string) =>
  db.session.deleteMany({ where: { tokenHash } });

declare global {
  namespace Express {
    interface Request {
      auth?: { user: User; tokenHash: string };
    }
  }
}

export const requireAuth: RequestHandler = async (req, _res, next) => {
  const token = /^Bearer (.+)$/.exec(req.headers.authorization ?? '')?.[1];
  const session =
    token &&
    (await db.session.findUnique({
      where: { tokenHash: hashToken(token) },
      include: { user: true },
    }));
  if (!session || session.expiresAt < new Date()) {
    throw new ApiError(401, 'UNAUTHORIZED');
  }
  req.auth = { user: session.user, tokenHash: session.tokenHash };
  next();
};

/** The signed-in user; only valid behind `requireAuth`. */
export const currentUser = (req: Request) => req.auth!.user;

export const requireRole =
  (role: Role): RequestHandler =>
  (req, _res, next) => {
    if (currentUser(req).role !== role) throw new ApiError(403, 'FORBIDDEN');
    next();
  };

/**
 * Call first in a transaction that gives an account new work. Writing to the
 * account's row makes it collide with a deletion happening at the same moment, so
 * one of the two is refused.
 */
export async function holdAccount(tx: Prisma.TransactionClient, userId: string) {
  const { count } = await tx.user.updateMany({
    where: { id: userId, deletedAt: null },
    data: { deletedAt: null },
  });
  if (count === 0) throw new ApiError(401, 'UNAUTHORIZED');
}

/** Never send a whole user row: it carries the password hash. */
export const publicUser = ({ id, name, phone, role, taskerStatus }: User) => ({
  id,
  name,
  phone,
  role,
  taskerStatus,
});
