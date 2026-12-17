// Starts the API for a test file, with one admin, and calls it like the app does.
import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { after, before } from 'node:test';
import { app } from '../src/app.ts';
import { db } from '../src/db.ts';
import { seedAdmin } from '../src/seed.ts';

export let base = '';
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

export async function call(method: string, path: string, token?: string, body?: object) {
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

export async function register(name: string, phone: string) {
  const result = await call('POST', '/auth/register', undefined, {
    name,
    phone,
    password: 'password123',
    otp: '123456',
  });
  assert.equal(result.status, 201);
  return { token: result.body.token as string, id: result.body.user.id as string };
}

export const login = async (phone: string, password: string) =>
  call('POST', '/auth/login', undefined, { phone, password });

/** Seeded by the migrations, at City Mall. */
export const cityMall = { lat: 31.97722, lng: 35.8375 };

export const task = {
  category: 'findItem',
  businessId: 'carrefour-city-mall',
  details: { item: 'شاحن', ifUnavailable: 'Call me', extra: 'x' },
};

/** Without the ID photos, which `applyAsTasker` uploads. */
export const application = {
  contactPhone: '0781111111',
  days: ['sat', 'sun', 'mon', 'tue', 'wed', 'thu', 'fri'],
  fromTime: '00:00',
  toTime: '23:59',
  categories: ['exchange', 'repair', 'findItem', 'custom'],
  home: cityMall,
  followMe: false,
  followInBackground: false,
  radiusKm: 30,
};

/** The smallest valid JPEG header is enough for the server's check. */
export const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3]);

export async function upload(token: string, bytes: Buffer = jpeg, type = 'image/jpeg') {
  const response = await fetch(`${base}/images`, {
    method: 'POST',
    headers: { 'content-type': type, authorization: `Bearer ${token}` },
    body: new Uint8Array(bytes),
  });
  const text = await response.text();
  return { status: response.status, body: text ? JSON.parse(text) : null };
}

/** Uploads three ID photos and applies with them. */
export async function applyAsTasker(token: string, changes: object = {}) {
  const [idFrontId, idBackId, selfieId] = await Promise.all(
    [1, 2, 3].map(async () => (await upload(token)).body?.id),
  );
  return call('PUT', '/me/application', token, {
    ...application,
    idFrontId,
    idBackId,
    selfieId,
    ...changes,
  });
}
