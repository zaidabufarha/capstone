// Edge cases. The test names are the checklist; `npm test` runs and prints them.
import assert from 'node:assert/strict';
import { describe, test } from 'node:test';
import { setTimeout as sleep } from 'node:timers/promises';
import { db } from '../src/db.ts';
import { application, applyAsTasker, base, call, cityMall, login, register, task } from './helpers.ts';

type Account = { id: string; token: string; phone: string };
type Result = Awaited<ReturnType<typeof call>>;
type Stage = 'OFFERED' | 'ACCEPTED' | 'IN_PROGRESS' | 'AWAITING_CONFIRMATION' | 'COMPLETED';
type Person = { name: string; phone: string | null; deleted: boolean };

let numbers = 0;
async function user(name = 'User'): Promise<Account> {
  const phone = `079${String(3_000_000 + ++numbers)}`;
  return { ...(await register(name, phone)), phone };
}

const admin = async () => (await login('0790000000', 'admin-password')).body.token as string;

const apply = (u: Account) => applyAsTasker(u.token);

const decide = async (u: Account, action: 'approve' | 'reject') =>
  call('POST', `/admin/applications/${u.id}/${action}`, await admin());

async function tasker(name = 'Tasker') {
  const u = await user(name);
  await apply(u);
  assert.equal((await decide(u, 'approve')).status, 204);
  return u;
}

const act = (u: Account, id: string, action: string, text?: string) =>
  call('POST', `/tasks/${id}/${action}`, u.token, text === undefined ? undefined : { text });

const post = (customer: Account) =>
  call('POST', '/tasks', customer.token, {
    category: 'repair',
    businessId: 'orange-city-mall',
    pickup: cityMall,
    details: {
      item: 'Phone',
      problem: 'Screen',
      pickupAddress: 'Secret street 1',
      notes: 'Door code 99',
    },
  });

/** A task between two people, moved to `stage`. */
async function taskAt(stage: Stage, customer: Account, worker: Account) {
  const id = (await post(customer)).body.id as string;
  const steps: [Stage, Account, string, string?][] = [
    ['ACCEPTED', worker, 'accept'],
    ['IN_PROGRESS', worker, 'start'],
    ['AWAITING_CONFIRMATION', worker, 'finish', 'Done'],
    ['COMPLETED', customer, 'confirm'],
  ];
  if (stage === 'OFFERED') return id;
  for (const [reached, actor, action, text] of steps) {
    assert.equal((await act(actor, id, action, text)).status, 204, action);
    if (reached === stage) break;
  }
  return id;
}

const remove = (u: Account, password = 'password123') =>
  call('DELETE', '/me', u.token, { password });

const board = async (u: Account) => (await call('GET', '/tasks', u.token)).body;

const reportsOn = async (taskId: string) =>
  (await call('GET', '/admin/reports', await admin())).body.filter(
    (r: { taskId: string }) => r.taskId === taskId,
  );

const resolve = async (reportId: string) =>
  call('POST', `/admin/reports/${reportId}/resolve`, await admin());

/** A closed account that shared a task: marked deleted, but still reachable by an admin. */
/** The contact fields, without the rating shown beside them. */
const contact = ({ name, phone, deleted }: Person) => ({ name, phone, deleted });

function assertKept(person: Person, name: string, u: Account) {
  assert.deepEqual(contact(person), { name, phone: `+962${u.phone.slice(1)}`, deleted: true });
}

const erased = { name: 'Deleted user', phone: null, deleted: true };

const adminTasks = async () => (await call('GET', '/admin/tasks', await admin())).body;

const adminTask = async (id: string) =>
  (await adminTasks()).find((t: { id: string }) => t.id === id);

const adminDoes = async (id: string, action: 'cancel' | 'complete') =>
  call('POST', `/admin/tasks/${id}/${action}`, await admin());

describe('deleting an account', () => {
  for (const stage of ['ACCEPTED', 'IN_PROGRESS', 'AWAITING_CONFIRMATION'] as const) {
    test(`is refused for both sides while a task is ${stage}, and changes nothing`, async () => {
      const [customer, worker] = [await user(), await tasker()];
      await taskAt(stage, customer, worker);
      const open = (await post(customer)).body.id;
      for (const u of [customer, worker]) {
        assert.equal((await remove(u)).body.error, 'ACTIVE_TASKS');
        assert.equal((await call('GET', '/me', u.token)).status, 200, 'still signed in');
      }
      assert.ok(await db.task.findUnique({ where: { id: open } }), 'open request survives');
    });
  }

  test('is allowed for both sides once the task is completed, keeping the history', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = await taskAt('COMPLETED', customer, worker);
    assert.equal((await remove(worker)).status, 204);
    const [kept] = (await board(customer)).requests;
    assert.equal(kept.id, id);
    assert.equal(kept.hasTasker, true);
    assert.equal((await remove(customer)).status, 204);
    const stored = await adminTask(id);
    assert.equal(stored.details.pickupAddress, 'Secret street 1');
    assert.equal(stored.details.notes, 'Door code 99');
    assert.equal(stored.events.length, 5);
    assertKept(stored.customer, 'User', customer);
    assertKept(stored.tasker, 'Tasker', worker);
  });

  test('needs the right password, and a wrong one does not sign you out', async () => {
    const u = await user();
    assert.equal((await remove(u, 'wrong-password')).body.error, 'WRONG_PASSWORD');
    assert.equal((await call('DELETE', '/me', u.token)).status, 400);
    assert.equal((await call('GET', '/me', u.token)).status, 200);
  });

  test('is never allowed for an admin', async () => {
    const result = await call('DELETE', '/me', await admin(), { password: 'admin-password' });
    assert.equal(result.body.error, 'ADMIN_CANNOT_DELETE');
  });

  test('signs out every device and frees the number for a clean new account', async () => {
    const [u, worker] = [await user(), await tasker()];
    await taskAt('COMPLETED', u, worker);
    const second = (await login(u.phone, 'password123')).body.token;
    assert.equal((await remove(u)).status, 204);
    assert.equal((await call('GET', '/me', u.token)).status, 401);
    assert.equal((await call('GET', '/me', second)).status, 401);
    assert.equal((await post(u)).status, 401);
    assert.equal((await login(u.phone, 'password123')).status, 401);
    const again = await register('Again', u.phone);
    assert.deepEqual(await board({ ...again, phone: u.phone }), {
      requests: [],
      offers: [],
      jobs: [],
    });
  });

  test('removes open requests, even ones a tasker already declined', async () => {
    const [customer, a, b] = [await user(), await tasker(), await tasker()];
    const id = (await post(customer)).body.id;
    await act(a, id, 'decline');
    assert.equal((await remove(customer)).status, 204);
    assert.ok(!(await board(b)).offers.some((t: { id: string }) => t.id === id));
    assert.equal((await act(b, id, 'accept')).body.error, 'TASK_TAKEN');
    assert.equal((await act(b, id, 'decline')).status, 204);
  });

  test('erases the name, number and requests of someone who never had a task accepted', async () => {
    const [u, worker] = [await user('Nobody'), await tasker()];
    const open = (await post(u)).body.id;
    const cancelled = (await post(u)).body.id;
    await act(u, cancelled, 'cancel');
    await act(worker, open, 'decline');
    assert.equal((await remove(u)).status, 204);
    const stored = await db.user.findUniqueOrThrow({ where: { id: u.id } });
    assert.equal(stored.name, 'Deleted user');
    assert.equal(stored.formerPhone, null);
    assert.equal(stored.passwordHash, '');
    assert.equal(await db.task.count({ where: { customerId: u.id } }), 0);
  });

  test('keeps the details after a cancelled task that a tasker had accepted', async () => {
    const [customer, worker] = [await user('Cara'), await tasker('Wael')];
    const id = await taskAt('ACCEPTED', customer, worker);
    await act(customer, id, 'cancel');
    await remove(customer);
    await remove(worker);
    const stored = await adminTask(id);
    assertKept(stored.customer, 'Cara', customer);
    assertKept(stored.tasker, 'Wael', worker);
  });

  test('keeps old and new accounts separate when a number registers again', async () => {
    const [u, worker] = [await user('Old owner'), await tasker()];
    const id = await taskAt('COMPLETED', u, worker);
    await remove(u);
    const again = await register('New owner', u.phone);
    assert.notEqual(again.id, u.id);
    assertKept((await adminTask(id)).customer, 'Old owner', u);
    // The new account can be deleted too, even with the same former number.
    assert.equal((await remove({ ...again, phone: u.phone })).status, 204);
  });

  test('removes a pending tasker application from the admin list', async () => {
    const u = await user();
    await apply(u);
    assert.equal((await remove(u)).status, 204);
    const pending = (await call('GET', '/admin/applications', await admin())).body;
    assert.ok(!pending.some((a: { userId: string }) => a.userId === u.id));
    assert.equal((await decide(u, 'approve')).body.error, 'ALREADY_DECIDED');
  });
});

describe('reports involving deleted accounts', () => {
  for (const gone of ['reporter', 'reported', 'both'] as const) {
    test(`stay readable, with contact details, when the ${gone === 'both' ? 'two people are' : `${gone} is`} deleted`, async () => {
      const [customer, worker] = [await user('Cara'), await tasker('Wael')];
      const id = await taskAt('COMPLETED', customer, worker);
      assert.equal((await act(customer, id, 'reports', 'Broke my phone')).status, 201);
      if (gone !== 'reported') assert.equal((await remove(customer)).status, 204);
      if (gone !== 'reporter') assert.equal((await remove(worker)).status, 204);

      const check = (report: { reporter: Person; reported: Person }) => {
        if (gone === 'reported') assert.equal(report.reporter.deleted, false);
        else assertKept(report.reporter, 'Cara', customer);
        if (gone === 'reporter') assert.equal(report.reported.deleted, false);
        else assertKept(report.reported, 'Wael', worker);
      };
      const [report] = await reportsOn(id);
      assert.equal(report.reason, 'Broke my phone');
      check(report);
      assert.equal((await resolve(report.id)).status, 204);
      // Resolved cases keep the same data.
      const [resolved] = await reportsOn(id);
      check(resolved);
      assert.equal(resolved.status, 'RESOLVED');
      assert.equal(resolved.task.details.pickupAddress, 'Secret street 1');
      assert.equal(resolved.task.events.length, 5);
    });
  }

  test('keep both sides of a dispute after both accounts are deleted', async () => {
    const [customer, worker] = [await user('Cara'), await tasker('Wael')];
    const id = await taskAt('COMPLETED', customer, worker);
    await act(customer, id, 'reports', 'Late');
    await act(worker, id, 'reports', 'Rude');
    await remove(customer);
    await remove(worker);
    const reports = await reportsOn(id);
    assert.equal(reports.length, 2);
    for (const r of reports) {
      assert.equal(r.reporter.deleted && r.reported.deleted, true);
      assert.ok(r.reporter.phone && r.reported.phone);
    }
  });

  test('show accounts erased before this rule without contact details', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = await taskAt('COMPLETED', customer, worker);
    await act(customer, id, 'reports', 'x');
    await remove(worker);
    await db.user.update({
      where: { id: worker.id },
      data: { name: 'Deleted user', formerPhone: null },
    });
    assert.deepEqual(contact((await reportsOn(id))[0].reported), erased);
  });

  test('can still be filed about someone who has since deleted their account', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = await taskAt('COMPLETED', customer, worker);
    await remove(worker);
    assert.equal((await act(customer, id, 'reports', 'Found damage later')).status, 201);
    assert.equal((await reportsOn(id))[0].reported.deleted, true);
  });

  test('cannot be filed by a deleted account', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = await taskAt('COMPLETED', customer, worker);
    await remove(worker);
    assert.equal((await act(worker, id, 'reports', 'Late')).status, 401);
  });

  test('do not stop the reported person deleting their account', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = await taskAt('COMPLETED', customer, worker);
    await act(customer, id, 'reports', 'Overcharged');
    assert.equal((await remove(worker)).status, 204);
    assert.equal((await reportsOn(id))[0].status, 'OPEN');
  });
});

describe('report rules', () => {
  test('work at every stage after acceptance, once per person', async () => {
    for (const stage of ['ACCEPTED', 'IN_PROGRESS', 'AWAITING_CONFIRMATION', 'COMPLETED'] as const) {
      const [customer, worker] = [await user(), await tasker()];
      const id = await taskAt(stage, customer, worker);
      for (const u of [customer, worker]) {
        assert.equal((await act(u, id, 'reports', 'Problem')).status, 201, stage);
        assert.equal((await act(u, id, 'reports', 'Again')).body.error, 'ALREADY_REPORTED');
      }
    }
  });

  test('are refused on an open task and from outsiders', async () => {
    const [customer, worker, outsider] = [await user(), await tasker(), await tasker()];
    const id = (await post(customer)).body.id;
    assert.equal((await act(customer, id, 'reports', 'x')).status, 404);
    assert.equal((await act(worker, id, 'reports', 'x')).status, 404);
    await act(worker, id, 'accept');
    assert.equal((await act(outsider, id, 'reports', 'x')).status, 404);
    assert.equal((await act(customer, 'no-such-task', 'reports', 'x')).status, 404);
  });

  test('sent twice at the same moment are stored once', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = await taskAt('ACCEPTED', customer, worker);
    const results = await Promise.all([1, 2, 3].map(() => act(customer, id, 'reports', 'x')));
    assert.deepEqual(results.map((r) => r.status).sort(), [201, 409, 409]);
    assert.equal((await reportsOn(id)).length, 1);
  });

  test('can only be resolved once, and only seen or resolved by an admin', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = await taskAt('ACCEPTED', customer, worker);
    await act(customer, id, 'reports', 'x');
    const [report] = await reportsOn(id);
    assert.equal((await call('GET', '/admin/reports', customer.token)).status, 403);
    assert.equal(
      (await call('POST', `/admin/reports/${report.id}/resolve`, customer.token)).status,
      403,
    );
    const results = await Promise.all([resolve(report.id), resolve(report.id)]);
    assert.deepEqual(results.map((r) => r.status).sort(), [204, 409]);
    assert.equal((await resolve('no-such-report')).status, 409);
  });
});

describe('task rules', () => {
  test('nobody can skip, repeat or do the other side of a step', async () => {
    const [customer, worker, other] = [await user(), await tasker(), await tasker()];
    const id = (await post(customer)).body.id;
    const refused = async (u: Account, actions: string[]) => {
      for (const action of actions) {
        assert.equal((await act(u, id, action, 'x')).status, 409, action);
      }
    };
    await refused(worker, ['start', 'finish', 'confirm']);
    await act(worker, id, 'accept');
    await refused(worker, ['accept', 'finish', 'confirm']);
    await refused(other, ['accept', 'start']);
    await refused(customer, ['start', 'confirm']);
    await act(worker, id, 'start');
    await refused(other, ['finish']);
    await refused(customer, ['finish', 'confirm']);
    await act(worker, id, 'finish', 'Done');
    await refused(worker, ['finish', 'confirm']);
    await act(customer, id, 'confirm');
    await refused(customer, ['confirm']);
    await refused(worker, ['accept', 'start', 'finish']);
  });

  test('give a task to exactly one of many taskers accepting at once', async () => {
    const customer = await user();
    const workers: Account[] = [];
    for (let i = 0; i < 6; i++) workers.push(await tasker());
    const id = (await post(customer)).body.id;
    const results = await Promise.all(workers.map((w) => act(w, id, 'accept')));
    assert.equal(results.filter((r) => r.status === 204).length, 1);
    assert.equal(await db.taskEvent.count({ where: { taskId: id, status: 'ACCEPTED' } }), 1);
  });

  test('record one entry when finish or confirm is pressed twice at once', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = await taskAt('IN_PROGRESS', customer, worker);
    await Promise.all([act(worker, id, 'finish', 'a'), act(worker, id, 'finish', 'b')]);
    await Promise.all([act(customer, id, 'confirm'), act(customer, id, 'confirm')]);
    for (const status of ['AWAITING_CONFIRMATION', 'COMPLETED'] as const) {
      assert.equal(await db.taskEvent.count({ where: { taskId: id, status } }), 1, status);
    }
  });

  test('let only approved taskers accept; a rejected applicant can apply again', async () => {
    const [customer, u] = [await user(), await user()];
    const id = (await post(customer)).body.id;
    assert.equal((await act(u, id, 'accept')).status, 403);
    await apply(u);
    assert.equal((await act(u, id, 'accept')).status, 403);
    await decide(u, 'reject');
    assert.equal((await act(u, id, 'accept')).status, 403);
    assert.equal((await apply(u)).body.taskerStatus, 'PENDING');
    await decide(u, 'approve');
    assert.equal((await apply(u)).body.error, 'ALREADY_APPROVED');
    assert.equal((await act(u, id, 'accept')).status, 204);
  });

  test('keep admins out of requesting, working and applying', async () => {
    const token = await admin();
    assert.equal((await call('GET', '/tasks', token)).status, 403);
    assert.equal((await call('POST', '/tasks', token, task)).status, 403);
    assert.equal((await call('PUT', '/me/application', token, application)).status, 403);
  });
});

describe('cancelling a task', () => {
  for (const stage of ['OFFERED', 'ACCEPTED'] as const) {
    test(`is open to the customer while ${stage}, and shows who did it`, async () => {
      const [customer, worker] = [await user(), await tasker()];
      const id = await taskAt(stage, customer, worker);
      assert.equal((await act(customer, id, 'cancel')).status, 204);
      const [mine] = (await board(customer)).requests;
      assert.equal(mine.status, 'CANCELLED');
      assert.equal(mine.closedBy, 'CUSTOMER');
      assert.equal(mine.history.at(-1).status, 'CANCELLED');
      const after = await board(worker);
      assert.ok(!after.offers.some((t: { id: string }) => t.id === id));
      assert.equal(after.jobs.length, stage === 'OFFERED' ? 0 : 1);
      assert.equal((await adminTask(id)).closedBy.name, 'User');
    });
  }

  for (const stage of ['IN_PROGRESS', 'AWAITING_CONFIRMATION', 'COMPLETED'] as const) {
    test(`is refused to the customer once ${stage}`, async () => {
      const [customer, worker] = [await user(), await tasker()];
      const id = await taskAt(stage, customer, worker);
      assert.equal((await act(customer, id, 'cancel')).status, 409);
      assert.equal((await adminTask(id)).status, stage);
    });
  }

  test('is refused to taskers, strangers and non-admins', async () => {
    const [customer, worker, stranger] = [await user(), await tasker(), await user()];
    const id = await taskAt('ACCEPTED', customer, worker);
    assert.equal((await act(worker, id, 'cancel')).status, 409);
    assert.equal((await act(stranger, id, 'cancel')).status, 409);
    assert.equal((await call('GET', '/admin/tasks', customer.token)).status, 403);
    for (const action of ['cancel', 'complete']) {
      const path = `/admin/tasks/${id}/${action}`;
      assert.equal((await call('POST', path, customer.token)).status, 403, action);
    }
    assert.equal((await adminTask(id)).status, 'ACCEPTED');
  });

  for (const stage of ['OFFERED', 'ACCEPTED', 'IN_PROGRESS', 'AWAITING_CONFIRMATION'] as const) {
    test(`by an admin works while ${stage} and frees both people`, async () => {
      const [customer, worker] = [await user(), await tasker()];
      const id = await taskAt(stage, customer, worker);
      assert.equal((await adminDoes(id, 'cancel')).status, 204);
      assert.equal((await board(customer)).requests[0].closedBy, 'ADMIN');
      for (const action of ['accept', 'start', 'finish', 'confirm', 'cancel']) {
        const actor = action === 'confirm' || action === 'cancel' ? customer : worker;
        assert.equal((await act(actor, id, action, 'x')).status, 409, action);
      }
      assert.equal((await remove(customer)).status, 204);
      assert.equal((await remove(worker)).status, 204);
    });
  }

  test('cannot undo a completed or already cancelled task', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const done = await taskAt('COMPLETED', customer, worker);
    const gone = await taskAt('ACCEPTED', customer, worker);
    await adminDoes(gone, 'cancel');
    for (const id of [done, gone, 'no-such-task']) {
      assert.equal((await adminDoes(id, 'cancel')).status, 409);
      assert.equal((await adminDoes(id, 'complete')).status, 409);
    }
  });

  test('still allows both sides to report an accepted task', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = await taskAt('ACCEPTED', customer, worker);
    await act(customer, id, 'cancel');
    for (const u of [customer, worker]) {
      assert.equal((await act(u, id, 'reports', 'x')).status, 201);
    }
  });

  test('at the same moment as the tasker starting leaves one winner', async () => {
    for (let i = 0; i < 5; i++) {
      const [customer, worker] = [await user(), await tasker()];
      const id = await taskAt('ACCEPTED', customer, worker);
      const results = await Promise.all([act(customer, id, 'cancel'), act(worker, id, 'start')]);
      assert.deepEqual(results.map((r) => r.status).sort(), [204, 409]);
      assert.equal(await db.taskEvent.count({ where: { taskId: id } }), 3);
    }
  });

  test('at the same moment as a tasker accepting always ends cancelled', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = (await post(customer)).body.id;
    const [cancel] = await Promise.all([act(customer, id, 'cancel'), act(worker, id, 'accept')]);
    assert.equal(cancel.status, 204);
    assert.equal((await adminTask(id)).status, 'CANCELLED');
  });
});

describe('admin job list', () => {
  test('marks only finished work awaiting confirmation as completed, recording the admin', async () => {
    const [customer, worker] = [await user(), await tasker()];
    for (const stage of ['OFFERED', 'ACCEPTED', 'IN_PROGRESS'] as const) {
      const early = await taskAt(stage, customer, worker);
      assert.equal((await adminDoes(early, 'complete')).status, 409, stage);
    }
    const id = await taskAt('AWAITING_CONFIRMATION', customer, worker);
    assert.equal((await adminDoes(id, 'complete')).status, 204);
    const stored = await adminTask(id);
    assert.equal(stored.status, 'COMPLETED');
    assert.equal(stored.closedBy.name, 'Admin');
    assert.equal((await act(customer, id, 'confirm')).status, 409);
  });

  test('completes a task once when the customer confirms at the same moment', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = await taskAt('AWAITING_CONFIRMATION', customer, worker);
    const results = await Promise.all([adminDoes(id, 'complete'), act(customer, id, 'confirm')]);
    assert.deepEqual(results.map((r) => r.status).sort(), [204, 409]);
    assert.equal(await db.taskEvent.count({ where: { taskId: id, status: 'COMPLETED' } }), 1);
  });

  test('never exposes password data', async () => {
    const text = JSON.stringify(await adminTasks());
    assert.ok(!/passwordHash|tokenHash|formerPhone/.test(text));
  });
});

describe('actions made while the same account is being deleted', () => {
  /** Stalls a deletion after its checks, runs `meanwhile`, then lets it finish. */
  async function duringDeletion(u: Account, meanwhile: () => Promise<Result>) {
    let deletion!: Promise<Result>;
    let other!: Promise<Result>;
    await db.$transaction(
      async (tx) => {
        // Deletion removes sessions after checking for active tasks; this holds it there.
        await tx.$queryRaw`SELECT 1 FROM "Session" WHERE "userId" = ${u.id} FOR UPDATE`;
        deletion = remove(u);
        for (let waited = 0; ; waited++) {
          const [{ n }] = await db.$queryRaw<{ n: number }[]>`
            SELECT count(*)::int AS n FROM pg_locks WHERE NOT granted`;
          if (n > 0) break;
          assert.ok(waited < 200, 'deletion never reached the pause');
          await sleep(25);
        }
        other = meanwhile();
        await Promise.race([other, sleep(1000)]);
      },
      { timeout: 20_000 },
    );
    const results = { deletion: await deletion, other: await other };
    for (const r of Object.values(results)) assert.ok(r.status < 500, `got ${r.status}`);
    return results;
  }

  /** No deleted account may be left holding unfinished work or a pending application. */
  async function assertNothingLeft(u: Account) {
    const stored = await db.user.findUniqueOrThrow({
      where: { id: u.id },
      include: { application: true },
    });
    if (!stored.deletedAt) return;
    const unfinished = await db.task.count({
      where: {
        status: { notIn: ['COMPLETED', 'CANCELLED'] },
        OR: [{ customerId: u.id }, { taskerId: u.id }],
      },
    });
    assert.equal(unfinished, 0, 'deleted account still has unfinished tasks');
    // The application itself stays, with its ID photos, for disputes.
    assert.equal(stored.taskerStatus, 'NOT_APPLIED');
  }

  test('a tasker accepting a job cannot end up deleted while holding it', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = (await post(customer)).body.id;
    const { deletion, other } = await duringDeletion(worker, () => act(worker, id, 'accept'));
    await assertNothingLeft(worker);
    assert.ok(!(deletion.status === 204 && other.status === 204), 'both succeeded');
  });

  test('a customer posting a request cannot leave it behind', async () => {
    const u = await user();
    const { deletion, other } = await duringDeletion(u, () => post(u));
    await assertNothingLeft(u);
    assert.ok(!(deletion.status === 204 && other.status === 201), 'both succeeded');
  });

  test('applying to be a tasker cannot leave an application behind', async () => {
    const u = await user();
    await duringDeletion(u, () => apply(u));
    await assertNothingLeft(u);
  });

  test('a customer whose request is being accepted is not deleted from under the tasker', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = (await post(customer)).body.id;
    await Promise.all([remove(customer), act(worker, id, 'accept')]);
    await assertNothingLeft(customer);
  });
});

describe('bad input and sessions', () => {
  const rejected = (result: { status: number }, what: string) =>
    assert.ok(result.status >= 400 && result.status < 500, `${what}: got ${result.status}`);

  test('invisible null characters are rejected, not crashed on', async () => {
    const [customer, worker] = [await user(), await tasker()];
    const id = await taskAt('IN_PROGRESS', customer, worker);
    const bad = 'a\u0000b';
    rejected(await call('PATCH', '/me', customer.token, { name: bad }), 'name');
    rejected(
      await call('POST', `/tasks/${id}/messages`, worker.token, { text: bad }),
      'chat message',
    );
    rejected(await act(customer, id, 'reports', bad), 'report');
    rejected(await act(worker, '%00', 'accept'), 'task address');
    rejected(
      await call('POST', '/tasks', customer.token, {
        ...task,
        details: { ...task.details, item: bad },
      }),
      'task',
    );
    rejected(
      await call('PUT', '/me/application', customer.token, { ...application, notes: bad }),
      'application',
    );
  });

  test('wrong types, huge or broken requests and past times get a 4xx', async () => {
    const u = await user();
    const send = (body: string) =>
      fetch(`${base}/tasks`, {
        method: 'POST',
        headers: { 'content-type': 'application/json', authorization: `Bearer ${u.token}` },
        body,
      });
    rejected(await send('{broken'), 'broken JSON');
    rejected(await send(JSON.stringify({ x: 'a'.repeat(40_000) })), 'huge body');
    rejected(await call('POST', '/tasks', u.token, { ...task, category: 'spaceTravel' }), 'type');
    rejected(await call('POST', '/tasks', u.token, { ...task, details: { place: 5 } }), 'number');
    rejected(await call('POST', '/tasks', u.token), 'empty');
    rejected(
      await call('POST', '/tasks', u.token, {
        ...task,
        details: { ...task.details, item: 'a'.repeat(1001) },
      }),
      'long text',
    );
    const past = await call('POST', '/tasks', u.token, {
      ...task,
      preferredTime: '2020-01-01T10:00:00Z',
    });
    assert.equal(past.body.error, 'TIME_IN_PAST');
    rejected(await call('PATCH', '/me', u.token, { name: '   ' }), 'blank name');
  });

  test('the same number registering twice at once makes one account', async () => {
    const body = { name: 'Twin', phone: '0795555555', password: 'password123', otp: '123456' };
    const results = await Promise.all(
      [1, 2].map(() => call('POST', '/auth/register', undefined, body)),
    );
    assert.deepEqual(results.map((r) => r.status).sort(), [201, 409]);
  });

  test('expired or made-up sessions are refused', async () => {
    const u = await user();
    await db.session.updateMany({ where: { userId: u.id }, data: { expiresAt: new Date(0) } });
    assert.equal((await call('GET', '/me', u.token)).status, 401);
    assert.equal((await call('GET', '/me', 'made-up')).status, 401);
    assert.equal((await call('GET', '/me')).status, 401);
  });
});
