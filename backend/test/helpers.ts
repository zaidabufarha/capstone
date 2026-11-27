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

export const task = {
  category: 'findItem',
  details: { place: 'Mall', item: 'شاحن', ifUnavailable: 'Call me', extra: 'x' },
};

export const application = {
  contactPhone: '0781111111',
  days: ['sun', 'mon'],
  fromTime: '09:00',
  toTime: '17:00',
  categories: ['findItem'],
  areas: 'Abdoun',
};
