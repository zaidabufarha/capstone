// Partner shops, prices, matching, chat, photos, ratings, tracking and push
// devices. The test names are the checklist.
import assert from 'node:assert/strict';
import { describe, test } from 'node:test';
import { db } from '../src/db.ts';
import { kmBetween } from '../src/geo.ts';
import { availableAt, reach, taskersToAlert } from '../src/matching.ts';
import { summarize } from '../src/ratings.ts';
import {
  application,
  applyAsTasker,
  base,
  call,
  cityMall,
  login,
  register,
  task,
  upload,
} from './helpers.ts';

type Account = { id: string; token: string };

let numbers = 0;
const user = (name = 'User'): Promise<Account> =>
  register(name, `078${String(4_000_000 + ++numbers)}`);

const admin = async () => (await login('0790000000', 'admin-password')).body.token as string;

/** An approved tasker; `changes` override the default work settings. */
async function tasker(changes: object = {}) {
  const u = await user('Tasker');
  assert.equal((await applyAsTasker(u.token, changes)).status, 200);
  assert.equal((await call('POST', `/admin/applications/${u.id}/approve`, await admin())).status, 204);
  return u;
}

const act = (u: Account, id: string, action: string, body?: object) =>
  call('POST', `/tasks/${id}/${action}`, u.token, body);

const board = async (u: Account) => (await call('GET', '/tasks', u.token)).body;

/** The tasker's offers among `ids`: other tests' open tasks share the database. */
const offersOf = async (u: Account, ...ids: string[]) =>
  (await board(u)).offers.filter((o: { id: string }) => ids.includes(o.id));

const post = async (u: Account, body: object) =>
  (await call('POST', '/tasks', u.token, body)).body.id as string;

/** Photos come back as bytes, not JSON. */
const image = (id: string, token: string) =>
  fetch(`${base}/images/${id}`, { headers: { authorization: `Bearer ${token}` } });

/** Abdoun, a few km from City Mall. */
const abdoun = { lat: 31.9467, lng: 35.8825 };
const aqaba = { lat: 29.532, lng: 35.0063 };

const exchange = {
  category: 'exchange',
  businessId: 'zara-city-mall',
  pickup: abdoun,
  details: {
    item: 'Shirt',
    replacement: 'Size M',
    ifUnavailable: 'Refund',
    pickupAddress: 'Building 4, floor 2',
  },
};

/** A task moved to completed between `customer` and `worker`. */
async function completed(customer: Account, worker: Account) {
  const id = (await call('POST', '/tasks', customer.token, task)).body.id as string;
  for (const [actor, action, body] of [
    [worker, 'accept'],
    [worker, 'start'],
    [worker, 'finish', { text: 'Done' }],
    [customer, 'confirm'],
  ] as const) {
    assert.equal((await act(actor, id, action, body)).status, 204, action);
  }
  return id;
}

describe('partner businesses and prices', () => {
  test('ten shops for each category but custom, named in both languages', async () => {
    const { body } = await call('GET', '/places/businesses', (await user()).token);
    for (const category of ['exchange', 'repair', 'findItem']) {
      const shops = body.filter((b: { categories: string[] }) => b.categories.includes(category));
      assert.equal(shops.length, 10, category);
    }
    assert.ok(body.every((b: { nameAr: string; branchAr: string }) => b.nameAr && b.branchAr));
    assert.ok(!body.some((b: { categories: string[] }) => b.categories.includes('custom')));
  });

  test('a pickup adds 0.25 JD per started km of the round trip, quoted and charged the same', async () => {
    const u = await user();
    const km = 2 * kmBetween(abdoun, cityMall);
    const expected = 5000 + 250 * Math.ceil(Math.round(km * 10) / 10);
    const quote = await call('POST', '/tasks/quote', u.token, exchange);
    assert.equal(quote.body.price, expected);
    const created = await call('POST', '/tasks', u.token, exchange);
    assert.equal(created.body.price, expected);
    assert.equal(created.body.business.id, 'zara-city-mall');
    assert.deepEqual(created.body.pickup, abdoun);
    // No pickup: the base price only.
    assert.equal((await call('POST', '/tasks/quote', u.token, task)).body.price, 4000);
  });

  test('only a listed shop of the right category is accepted, and pickups are required', async () => {
    const u = await user();
    const post = (body: object) => call('POST', '/tasks', u.token, { ...exchange, ...body });
    assert.equal((await post({ businessId: 'no-such-shop' })).body.error, 'UNKNOWN_BUSINESS');
    assert.equal((await post({ businessId: 'carrefour-city-mall' })).body.error, 'UNKNOWN_BUSINESS');
    assert.equal((await post({ businessId: null })).body.error, 'MISSING_FIELD');
    assert.equal((await post({ pickup: null })).body.error, 'MISSING_FIELD');
    assert.equal((await post({ pickup: { lat: 99, lng: 0 } })).status, 400);
  });

  test('custom tasks keep a typed place and ignore any shop or pickup sent', async () => {
    const u = await user();
    const created = await call('POST', '/tasks', u.token, {
      category: 'custom',
      businessId: 'zara-city-mall',
      pickup: abdoun,
      details: { title: 'Queue', place: 'Licensing dept', instructions: 'Wait', outcome: 'Paper' },
    });
    assert.equal(created.status, 201);
    assert.equal(created.body.business, null);
    assert.equal(created.body.pickup, null);
    assert.equal(created.body.price, 7000);
  });
});

describe('matching offers to taskers', () => {
  test('a tasker sees only their categories', async () => {
    const worker = await tasker({ categories: ['repair'] });
    assert.deepEqual(await offersOf(worker, await post(await user(), task)), []);
  });

  test('a tasker sees offers within their radius of home, nearest first with the distance', async () => {
    const far = await tasker({ home: aqaba, radiusKm: 30 });
    const near = await tasker({ home: abdoun, radiusKm: 30 });
    const customer = await user();
    const ids = [await post(customer, task), await post(customer, exchange)];
    assert.deepEqual(await offersOf(far, ...ids), []);
    const distances = (await offersOf(near, ...ids)).map((o: { distanceKm: number }) => o.distanceKm);
    assert.equal(distances.length, 2);
    assert.deepEqual([...distances].sort((a, b) => a - b), distances);
  });

  test('"where I am" counts only while the last position is fresh', async () => {
    const worker = await tasker({ home: null, followMe: true, radiusKm: 5 });
    const id = await post(await user(), task);
    assert.deepEqual(await offersOf(worker, id), [], 'no position yet');
    assert.equal((await call('PUT', '/me/location', worker.token, cityMall)).status, 204);
    assert.equal((await offersOf(worker, id)).length, 1);
    await db.user.update({
      where: { id: worker.id },
      data: { lastLocatedAt: new Date(Date.now() - 3 * 60 * 60_000) },
    });
    assert.deepEqual(await offersOf(worker, id), [], 'stale position');
  });

  test('custom tasks, which have no location, reach every tasker of that category', async () => {
    const worker = await tasker({ home: aqaba, radiusKm: 1, categories: ['custom'] });
    const id = await post(await user(), {
      category: 'custom',
      details: { title: 'Queue', place: 'Anywhere', instructions: 'Wait', outcome: 'Paper' },
    });
    const [offer] = await offersOf(worker, id);
    assert.equal(offer.distanceKm, null);
  });

  test('offers outside working hours are listed but do not alert', async () => {
    const today = new Intl.DateTimeFormat('en-US', { timeZone: 'Asia/Amman', weekday: 'short' })
      .format(new Date())
      .toLowerCase();
    const off = await tasker({ days: application.days.filter((d) => d !== today) });
    const on = await tasker();
    const id = await post(await user(), task);
    assert.equal((await offersOf(off, id))[0].alert, false);
    assert.equal((await offersOf(on, id))[0].alert, true);
  });

  test('push recipients are the near, working, approved taskers of that category', async () => {
    const customer = await user();
    const near = await tasker({ categories: ['findItem'] });
    const far = await tasker({ home: aqaba, radiusKm: 2 });
    const pending = await user();
    await applyAsTasker(pending.token);
    const ids = await taskersToAlert({
      category: 'findItem',
      customerId: customer.id,
      preferredTime: null,
      point: cityMall,
    });
    assert.ok(ids.includes(near.id));
    assert.ok(!ids.includes(far.id));
    assert.ok(!ids.includes(pending.id));
    assert.ok(!ids.includes(customer.id));
  });

  test('working hours follow Amman time and can run past midnight', () => {
    const hours = { days: ['fri'], fromTime: '20:00', toTime: '02:00' };
    // 2026-12-11 is a Friday; Amman is UTC+3.
    assert.equal(availableAt(hours, new Date('2026-12-11T18:30:00Z')), true, '21:30');
    assert.equal(availableAt(hours, new Date('2026-12-11T10:00:00Z')), false, '13:00');
    assert.equal(availableAt(hours, new Date('2026-12-10T18:30:00Z')), false, 'Thursday');
  });

  test('reach uses the nearer of home and a fresh position', () => {
    const area = { homeLat: aqaba.lat, homeLng: aqaba.lng, followMe: true, radiusKm: 10 };
    const here = { lastLat: cityMall.lat, lastLng: cityMall.lng, lastLocatedAt: new Date() };
    assert.equal(reach(area, here, cityMall).ok, true);
    assert.equal(reach({ ...area, followMe: false }, here, cityMall).ok, false);
  });
});

describe('chat', () => {
  test('opens when a tasker accepts, closes when the task ends, and stays readable', async () => {
    const [customer, worker, stranger] = [await user(), await tasker(), await user()];
    const id = (await call('POST', '/tasks', customer.token, task)).body.id;
    const say = (u: Account, body: object) => call('POST', `/tasks/${id}/messages`, u.token, body);
    assert.equal((await say(customer, { text: 'Hi' })).body.error, 'CHAT_CLOSED');
    await act(worker, id, 'accept');
    assert.equal((await say(customer, { text: 'Hi' })).status, 201);
    assert.equal((await say(worker, { text: 'On my way' })).status, 201);
    assert.equal((await say(worker, {})).body.error, 'MISSING_FIELD');
    assert.equal((await say(stranger, { text: 'Hey' })).status, 404);
    assert.equal((await call('GET', `/tasks/${id}/messages`, stranger.token)).status, 404);

    const seen = (await call('GET', `/tasks/${id}/messages`, worker.token)).body;
    assert.deepEqual(
      seen.map((m: { text: string; mine: boolean }) => [m.text, m.mine]),
      [
        ['Hi', false],
        ['On my way', true],
      ],
    );
    await act(customer, id, 'cancel');
    assert.equal((await say(worker, { text: 'Late' })).body.error, 'CHAT_CLOSED');
    assert.equal((await call('GET', `/tasks/${id}/messages`, customer.token)).body.length, 2);

    const forAdmin = (await call('GET', `/admin/tasks/${id}/messages`, await admin())).body;
    assert.deepEqual(
      forAdmin.map((m: { fromCustomer: boolean }) => m.fromCustomer),
      [true, false],
    );
    assert.equal((await call('GET', `/admin/tasks/${id}/messages`, customer.token)).status, 403);
  });

  test('photos are seen by both sides and admins, never by others, and are used once', async () => {
    const [customer, worker, stranger] = [await user(), await tasker(), await user()];
    const id = (await call('POST', '/tasks', customer.token, task)).body.id;
    await act(worker, id, 'accept');
    const photo = (await upload(worker.token)).body.id;
    assert.equal((await act(customer, id, 'messages', { imageId: photo })).body.error, 'INVALID_IMAGE');
    assert.equal((await act(worker, id, 'messages', { imageId: photo })).status, 201);
    assert.equal((await act(worker, id, 'messages', { imageId: photo })).body.error, 'INVALID_IMAGE');
    assert.equal((await image(photo, customer.token)).status, 200);
    assert.equal((await image(photo, await admin())).status, 200);
    assert.equal((await image(photo, stranger.token)).status, 404);
  });
});

describe('photos and applications', () => {
  test('only JPEG or PNG bytes are stored, whatever the header claims', async () => {
    const u = await user();
    assert.equal((await upload(u.token, Buffer.from('not a picture'))).status, 400);
    assert.equal((await upload(u.token, Buffer.from('<svg/>'), 'image/png')).status, 400);
    assert.equal((await upload(u.token)).status, 201);
  });

  test('ID photos are seen by their owner and admins only', async () => {
    const [applicant, other] = [await user(), await user()];
    await applyAsTasker(applicant.token);
    const [pending] = (await call('GET', '/admin/applications', await admin())).body.filter(
      (a: { userId: string }) => a.userId === applicant.id,
    );
    for (const id of [pending.idFrontId, pending.idBackId, pending.selfieId]) {
      assert.equal((await image(id, other.token)).status, 404);
      assert.equal((await image(id, applicant.token)).status, 200);
      const response = await image(id, await admin());
      assert.equal(response.status, 200);
      assert.equal(response.headers.get('content-type'), 'image/jpeg');
    }
  });

  test('applying needs three different photos of your own, and an area', async () => {
    const [u, other] = [await user(), await user()];
    const theirs = (await upload(other.token)).body.id;
    assert.equal((await applyAsTasker(u.token, { selfieId: theirs })).body.error, 'INVALID_IMAGE');
    const mine = (await upload(u.token)).body.id;
    assert.equal(
      (await applyAsTasker(u.token, { idFrontId: mine, idBackId: mine })).body.error,
      'INVALID_IMAGE',
    );
    assert.equal(
      (await applyAsTasker(u.token, { home: null, followMe: false })).body.error,
      'NO_AREA',
    );
    assert.equal((await applyAsTasker(u.token)).body.taskerStatus, 'PENDING');
  });

  test('approved taskers change their work settings at once; others cannot', async () => {
    const customer = await user();
    assert.equal(
      (await call('PATCH', '/me/application', customer.token, application)).body.error,
      'NOT_APPROVED',
    );
    const worker = await tasker();
    const id = await post(customer, task);
    assert.equal((await offersOf(worker, id)).length, 1);
    const changed = await call('PATCH', '/me/application', worker.token, {
      ...application,
      categories: ['repair'],
      radiusKm: 12,
    });
    assert.equal(changed.body.work.radiusKm, 12);
    assert.equal(changed.body.taskerStatus, 'APPROVED');
    assert.deepEqual(await offersOf(worker, id), []);
    assert.deepEqual((await call('GET', '/me', worker.token)).body.work.categories, ['repair']);
  });

  test('ID photos are kept after the account is deleted', async () => {
    const u = await user();
    await applyAsTasker(u.token);
    const stored = await db.taskerApplication.findUniqueOrThrow({ where: { userId: u.id } });
    assert.equal((await call('DELETE', '/me', u.token, { password: 'password123' })).status, 204);
    assert.equal(await db.image.count({ where: { id: stored.selfieId } }), 1);
  });
});

describe('ratings', () => {
  test('each side rates the other once, only after completion', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const open = (await call('POST', '/tasks', customer.token, task)).body.id;
    assert.equal((await act(customer, open, 'rating', { stars: 5 })).status, 409);
    const id = await completed(customer, worker);
    assert.equal((await act(customer, id, 'rating', { stars: 6 })).status, 400);
    assert.equal((await act(customer, id, 'rating', { stars: 4 })).status, 201);
    assert.equal((await act(customer, id, 'rating', { stars: 1 })).body.error, 'ALREADY_RATED');
    assert.equal((await act(worker, id, 'rating', { stars: 2 })).status, 201);
    assert.equal((await act(await user(), id, 'rating', { stars: 1 })).status, 404);
    const mine = (await board(customer)).requests.find((t: { id: string }) => t.id === id);
    assert.equal(mine.myRating, 4);
    const job = await (await call('GET', '/admin/tasks', await admin())).body.find(
      (t: { id: string }) => t.id === id,
    );
    assert.equal(job.starsForTasker, 4);
    assert.equal(job.starsForCustomer, 2);
  });

  test('scores show as "New" under three ratings, then a Bayesian average', async () => {
    const [worker, customer] = [await tasker(), await user()];
    const scores = async () => (await call('GET', '/me', worker.token)).body.ratings.asTasker;
    for (const stars of [5, 5]) {
      await act(customer, await completed(customer, worker), 'rating', { stars });
    }
    assert.deepEqual(await scores(), { score: null, count: 2 });
    await act(customer, await completed(customer, worker), 'rating', { stars: 1 });
    // (5 × 4 + 5 + 5 + 1) / (5 + 3) = 3.875
    assert.deepEqual(await scores(), { score: 3.9, count: 3 });
    // The customer side is scored separately.
    assert.deepEqual((await call('GET', '/me', worker.token)).body.ratings.asCustomer, {
      score: null,
      count: 0,
    });
  });

  test('the Bayesian average pulls few ratings towards 4', () => {
    assert.deepEqual(summarize(1, 1), { score: null, count: 1 });
    assert.equal(summarize(3, 3).score, 2.9);
    // (20 + 500) / 105 ≈ 4.95: many ratings outweigh the starting 4.
    assert.equal(summarize(500, 100).score, 5);
  });

  test("a tasker sees the customer's rating on offers", async () => {
    const [customer, worker] = [await user(), await tasker()];
    const [offer] = await offersOf(worker, await post(customer, task));
    assert.deepEqual(offer.otherRating, { score: null, count: 0 });
  });
});

describe('live location', () => {
  test('the customer sees the tasker only while the task is accepted or in progress', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = (await call('POST', '/tasks', customer.token, task)).body.id;
    await call('PUT', '/me/location', worker.token, abdoun);
    const located = async () =>
      (await board(customer)).requests.find((t: { id: string }) => t.id === id).taskerLocation;
    assert.equal(await located(), null, 'offered');
    await act(worker, id, 'accept');
    assert.deepEqual(
      { lat: (await located()).lat, lng: (await located()).lng },
      abdoun,
    );
    await act(worker, id, 'start');
    assert.ok(await located());
    await act(worker, id, 'finish', { text: 'Done' });
    assert.equal(await located(), null, 'finished');
  });

  test('positions are checked and forgotten when the account is deleted', async () => {
    const u = await user();
    assert.equal((await call('PUT', '/me/location', u.token, { lat: 120, lng: 0 })).status, 400);
    await call('PUT', '/me/location', u.token, abdoun);
    await call('DELETE', '/me', u.token, { password: 'password123' });
    const stored = await db.user.findUniqueOrThrow({ where: { id: u.id } });
    assert.equal(stored.lastLat, null);
  });
});

describe('push devices', () => {
  test('a phone is registered per session and forgotten at logout', async () => {
    const u = await user();
    const device = { token: 'fcm-token-1', language: 'ar' };
    assert.equal((await call('PUT', '/me/device', u.token, device)).status, 204);
    assert.equal((await call('PUT', '/me/device', u.token, device)).status, 204);
    assert.equal(await db.deviceToken.count({ where: { token: 'fcm-token-1' } }), 1);
    assert.equal(
      (await call('PUT', '/me/device', u.token, { ...device, language: 'fr' })).status,
      400,
    );
    await call('POST', '/auth/logout', u.token);
    assert.equal(await db.deviceToken.count({ where: { token: 'fcm-token-1' } }), 0);
  });
});
