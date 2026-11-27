import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { after, before, test } from 'node:test';
import { app } from '../src/app.ts';
import { db } from '../src/db.ts';
import { seedAdmin } from '../src/seed.ts';
import { normalizeJordanPhone } from '../src/validation.ts';

let base = '';
let server: ReturnType<typeof app.listen>;

before(async () => {
  process.env.ADMIN_PHONE = '0790000000';
  process.env.ADMIN_PASSWORD = 'admin-password';
  await seedAdmin();
  server = app.listen(0);
  base = `http://localhost:${(server.address() as AddressInfo).port}`;
});

after(async () => {
  server.close();
  await db.$disconnect();
});

async function call(method: string, path: string, token?: string, body?: object) {
  const response = await fetch(base + path, {
    method,
    headers: {
      'content-type': 'application/json',
      ...(token && { authorization: `Bearer ${token}` }),
    },
    body: body && JSON.stringify(body),
  });
  const text = await response.text();
  return { status: response.status, body: text ? JSON.parse(text) : null };
}

async function register(name: string, phone: string) {
  const result = await call('POST', '/auth/register', undefined, {
    name,
    phone,
    password: 'password123',
    otp: '123456',
  });
  assert.equal(result.status, 201);
  return { token: result.body.token as string, id: result.body.user.id as string };
}

const login = async (phone: string, password: string) =>
  call('POST', '/auth/login', undefined, { phone, password });

const task = {
  category: 'findItem',
  details: { place: 'Mall', item: 'شاحن', ifUnavailable: 'Call me', extra: 'x' },
};

const application = {
  contactPhone: '0781111111',
  days: ['sun', 'mon'],
  fromTime: '09:00',
  toTime: '17:00',
  categories: ['findItem'],
  areas: 'Abdoun',
};

test('Jordanian mobile numbers are normalised and others rejected', () => {
  for (const valid of ['0791234567', '791234567', '+962 79 123 4567', '00962791234567', '٠٧٩١٢٣٤٥٦٧']) {
    assert.equal(normalizeJordanPhone(valid), '+962791234567', valid);
  }
  for (const invalid of ['0761234567', '079123456', '07912345678', '061234567', '+971791234567', 'abc']) {
    assert.equal(normalizeJordanPhone(invalid), null, invalid);
  }
});

test('registration, login, logout and account settings', async () => {
  const bad = { name: 'A', phone: '0791000001', password: 'password123', otp: '000000' };
  assert.equal((await call('POST', '/auth/register', undefined, bad)).body.error, 'WRONG_OTP');
  assert.equal(
    (await call('POST', '/auth/register', undefined, { ...bad, password: 'short' })).body.error,
    'WEAK_PASSWORD',
  );
  const user = await register('Sara', '0791000001');
  assert.equal(
    (await call('POST', '/auth/otp', undefined, { phone: '+962791000001' })).body.error,
    'PHONE_TAKEN',
  );

  const stored = await db.user.findUniqueOrThrow({ where: { id: user.id } });
  assert.ok(!stored.passwordHash.includes('password123'));

  const me = await call('GET', '/me', user.token);
  assert.equal(me.body.phone, '+962791000001');
  assert.equal(me.body.passwordHash, undefined);
  assert.equal((await call('PATCH', '/me', user.token, { name: 'Sara K' })).body.name, 'Sara K');

  const second = (await login('0791000001', 'password123')).body.token;
  const change = { currentPassword: 'nope', newPassword: 'new-password' };
  assert.equal((await call('PUT', '/me/password', user.token, change)).status, 400);
  change.currentPassword = 'password123';
  assert.equal((await call('PUT', '/me/password', user.token, change)).status, 204);
  assert.equal((await call('GET', '/me', second)).status, 401, 'other devices signed out');
  assert.equal((await login('0791000001', 'password123')).status, 401);

  assert.equal((await call('POST', '/auth/logout', user.token)).status, 204);
  assert.equal((await call('GET', '/me', user.token)).status, 401);
});

test('apply, approve, race to accept, finish, report and delete', async () => {
  const customer = await register('Customer', '0792000001');
  const worker = await register('Worker', '0792000002');
  const rival = await register('Rival', '0792000003');
  const admin = (await login('0790000000', 'admin-password')).body.token;

  const created = await call('POST', '/tasks', customer.token, task);
  assert.equal(created.status, 201);
  assert.equal(created.body.price, 4);
  assert.equal(created.body.details.extra, undefined);
  const id = created.body.id;
  assert.equal(
    (await call('POST', '/tasks', customer.token, { ...task, details: { place: ' ' } })).body.error,
    'MISSING_FIELD',
  );

  // Not approved yet: sees no offers and cannot accept.
  assert.deepEqual((await call('GET', '/tasks', worker.token)).body.offers, []);
  assert.equal((await call('POST', `/tasks/${id}/accept`, worker.token)).status, 403);

  for (const user of [worker, rival]) {
    assert.equal(
      (await call('PUT', '/me/application', user.token, application)).body.taskerStatus,
      'PENDING',
    );
  }
  assert.equal((await call('GET', '/admin/applications', worker.token)).status, 403);
  assert.equal((await call('GET', '/admin/applications', admin)).body.length, 2);
  for (const user of [worker, rival]) {
    assert.equal(
      (await call('POST', `/admin/applications/${user.id}/approve`, admin)).status,
      204,
    );
  }
  assert.equal(
    (await call('POST', `/admin/applications/${worker.id}/reject`, admin)).status,
    409,
  );

  // Customers never get their own task as an offer.
  await call('PUT', '/me/application', customer.token, application);
  await call('POST', `/admin/applications/${customer.id}/approve`, admin);
  assert.deepEqual((await call('GET', '/tasks', customer.token)).body.offers, []);
  assert.equal((await call('POST', `/tasks/${id}/accept`, customer.token)).status, 409);

  const [first, other] = await Promise.all(
    [worker, rival].map((u) => call('POST', `/tasks/${id}/accept`, u.token)),
  );
  assert.deepEqual([first.status, other.status].sort(), [204, 409]);
  const [winner, loser] = first.status === 204 ? [worker, rival] : [rival, worker];

  assert.equal((await call('POST', `/tasks/${id}/start`, loser.token)).status, 409);
  assert.equal((await call('POST', `/tasks/${id}/start`, winner.token)).status, 204);
  assert.equal(
    (await call('POST', `/tasks/${id}/updates`, winner.token, { text: 'On my way' })).status,
    204,
  );
  assert.equal((await call('POST', `/tasks/${id}/finish`, winner.token, { text: ' ' })).status, 400);
  assert.equal(
    (await call('POST', `/tasks/${id}/finish`, winner.token, { text: 'Receipt 17' })).status,
    204,
  );
  assert.equal((await call('POST', `/tasks/${id}/confirm`, winner.token)).status, 409);

  // Active tasks block account deletion.
  const wrong = await call('DELETE', '/me', customer.token, { password: 'password123' });
  assert.equal(wrong.body.error, 'ACTIVE_TASKS');
  assert.equal((await call('POST', `/tasks/${id}/confirm`, customer.token)).status, 204);

  const done = (await call('GET', '/tasks', customer.token)).body.requests[0];
  assert.equal(done.status, 'COMPLETED');
  assert.deepEqual(
    done.history.map((e: { status: string; update: string | null }) => e.update ?? e.status),
    ['OFFERED', 'ACCEPTED', 'IN_PROGRESS', 'On my way', 'AWAITING_CONFIRMATION', 'COMPLETED'],
  );

  const reason = { text: 'Was rude' };
  assert.equal((await call('POST', `/tasks/${id}/reports`, loser.token, reason)).status, 404);
  assert.equal((await call('POST', `/tasks/${id}/reports`, customer.token, reason)).status, 201);
  assert.equal((await call('POST', `/tasks/${id}/reports`, customer.token, reason)).status, 409);
  const reports = (await call('GET', '/admin/reports', admin)).body;
  assert.equal(reports.length, 1);
  assert.equal(reports[0].reporter.name, 'Customer');
  assert.equal(reports[0].reporter.passwordHash, undefined);
  assert.equal(
    (await call('POST', `/admin/reports/${reports[0].id}/resolve`, admin)).status,
    204,
  );
  assert.deepEqual((await call('GET', '/admin/reports', admin)).body, []);

  // A declined offer is hidden only from the tasker who declined it.
  const next = (await call('POST', '/tasks', customer.token, task)).body.id;
  await call('POST', `/tasks/${next}/decline`, worker.token);
  assert.equal((await call('GET', '/tasks', worker.token)).body.offers.length, 0);
  assert.equal((await call('GET', '/tasks', rival.token)).body.offers.length, 1);

  assert.equal((await call('DELETE', '/me', customer.token, { password: 'password123' })).status, 204);
  assert.equal((await call('GET', '/me', customer.token)).status, 401);
  assert.equal((await login('0792000001', 'password123')).status, 401);
  assert.equal((await call('GET', '/tasks', rival.token)).body.offers.length, 0);
  assert.equal((await db.user.findUniqueOrThrow({ where: { id: customer.id } })).name, 'Deleted user');
  assert.equal((await call('DELETE', '/me', admin, { password: 'admin-password' })).status, 403);
  // The number is free to register again.
  await register('Again', '0792000001');
});
