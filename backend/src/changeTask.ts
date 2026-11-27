import { holdAccount } from './auth.ts';
import { db } from './db.ts';
import { ApiError } from './errors.ts';
import type { Prisma, TaskStatus } from './generated/prisma/client.ts';

/**
 * Changes a task only if it still matches `where`, in a single statement, so two
 * people (or two taps) can never both succeed. Also records the timeline entry.
 */
export async function changeTask(
  where: Prisma.TaskWhereUniqueInput,
  data: Prisma.TaskUncheckedUpdateManyInput,
  event: { status: TaskStatus; update?: string },
  conflict = 'TASK_CHANGED',
  newWorkFor?: string,
) {
  await db.$transaction(async (tx) => {
    if (newWorkFor) await holdAccount(tx, newWorkFor);
    const { count } = await tx.task.updateMany({ where, data });
    if (count === 0) throw new ApiError(409, conflict);
    await tx.taskEvent.create({ data: { ...event, taskId: where.id! } });
  });
}
