import { Router } from 'express';
import { z } from 'zod';
import { account } from '../account.ts';
import { createSession, endSession, hashPassword, requireAuth, verifyPassword } from '../auth.ts';
import { db } from '../db.ts';
import { ApiError } from '../errors.ts';
import { name, parse, password, phone } from '../validation.ts';

// shortcut: every phone "receives" this code and login attempts are unlimited;
// send real codes by SMS and add rate limiting before real users sign up.
const OTP_CODE = '123456';

export const authRoutes = Router();

async function assertPhoneFree(value: string) {
  if (await db.user.findUnique({ where: { phone: value } })) {
    throw new ApiError(409, 'PHONE_TAKEN');
  }
}

authRoutes.post('/otp', async (req, res) => {
  const body = parse(z.object({ phone }), req.body);
  await assertPhoneFree(body.phone);
  res.status(204).end();
});

authRoutes.post('/register', async (req, res) => {
  const body = parse(
    z.object({ name, phone, password, otp: z.string() }),
    req.body,
  );
  if (body.otp !== OTP_CODE) throw new ApiError(400, 'WRONG_OTP');
  await assertPhoneFree(body.phone);
  const user = await db.user.create({
    data: {
      name: body.name,
      phone: body.phone,
      passwordHash: await hashPassword(body.password),
    },
  });
  res.status(201).json({ token: await createSession(user.id), user: await account(user) });
});

authRoutes.post('/login', async (req, res) => {
  const body = parse(
    z.object({ phone, password: z.string().max(128) }),
    req.body,
  );
  const user = await db.user.findUnique({ where: { phone: body.phone } });
  if (!user || !(await verifyPassword(body.password, user.passwordHash))) {
    throw new ApiError(401, 'WRONG_LOGIN');
  }
  res.json({ token: await createSession(user.id), user: await account(user) });
});

authRoutes.post('/logout', requireAuth, async (req, res) => {
  await endSession(req.auth!.tokenHash);
  res.status(204).end();
});
