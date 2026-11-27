import { hashPassword } from './auth.ts';
import { db } from './db.ts';
import { normalizeJordanPhone, password } from './validation.ts';

/** Creates the first admin from the environment, only while no admin exists. */
export async function seedAdmin() {
  if (await db.user.findFirst({ where: { role: 'ADMIN' } })) return;

  const phone = normalizeJordanPhone(process.env.ADMIN_PHONE ?? '');
  const secret = password.safeParse(process.env.ADMIN_PASSWORD);
  if (!phone || !secret.success) {
    console.warn(
      'No admin yet: set ADMIN_PHONE (Jordanian mobile) and ADMIN_PASSWORD (8+ characters).',
    );
    return;
  }
  if (await db.user.findUnique({ where: { phone } })) {
    console.warn('No admin created: ADMIN_PHONE already belongs to another account.');
    return;
  }
  await db.user.create({
    data: {
      name: 'Admin',
      phone,
      passwordHash: await hashPassword(secret.data),
      role: 'ADMIN',
    },
  });
  console.log('Created the first admin.');
}
