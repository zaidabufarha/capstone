// Which taskers an open task is for: by category, distance and working hours.
import { db } from './db.ts';
import { kmBetween } from './geo.ts';
import type { Point } from './validation.ts';

/** A "where I am now" older than this no longer counts. */
const FOLLOW_FRESH_MS = 2 * 60 * 60_000;

type Area = {
  homeLat: number | null;
  homeLng: number | null;
  followMe: boolean;
  radiusKm: number;
};
type Located = { lastLat: number | null; lastLng: number | null; lastLocatedAt: Date | null };

/** Where a task happens: the pickup, else the shop; null for custom tasks. */
export function taskPoint(task: {
  pickupLat: number | null;
  pickupLng: number | null;
  business: { lat: number; lng: number } | null;
}): Point | null {
  if (task.pickupLat !== null && task.pickupLng !== null) {
    return { lat: task.pickupLat, lng: task.pickupLng };
  }
  return task.business;
}

/**
 * Whether the task is within the tasker's radius of home or of where they are,
 * and the nearer distance. Tasks with no location reach everyone.
 */
export function reach(area: Area, tasker: Located, point: Point | null, now = Date.now()) {
  if (!point) return { ok: true, km: null };
  const distances: number[] = [];
  if (area.homeLat !== null && area.homeLng !== null) {
    distances.push(kmBetween({ lat: area.homeLat, lng: area.homeLng }, point));
  }
  if (
    area.followMe &&
    tasker.lastLat !== null &&
    tasker.lastLng !== null &&
    tasker.lastLocatedAt &&
    now - tasker.lastLocatedAt.getTime() < FOLLOW_FRESH_MS
  ) {
    distances.push(kmBetween({ lat: tasker.lastLat, lng: tasker.lastLng }, point));
  }
  const km = distances.length ? Math.min(...distances) : null;
  return { ok: km !== null && km <= area.radiusKm, km };
}

const ammanClock = new Intl.DateTimeFormat('en-US', {
  timeZone: 'Asia/Amman',
  weekday: 'short',
  hour: '2-digit',
  minute: '2-digit',
  hourCycle: 'h23',
});

/** Whether `when`, in Amman time, falls on the tasker's days and hours. */
export function availableAt(
  hours: { days: string[]; fromTime: string; toTime: string },
  when: Date,
) {
  const part = (type: string) =>
    ammanClock.formatToParts(when).find((p) => p.type === type)!.value;
  if (!hours.days.includes(part('weekday').toLowerCase())) return false;
  const time = `${part('hour')}:${part('minute')}`;
  // A window like 20:00–02:00 runs past midnight.
  return hours.fromTime <= hours.toTime
    ? time >= hours.fromTime && time < hours.toTime
    : time >= hours.fromTime || time < hours.toTime;
}

/** Approved taskers to notify about a new task: right category, near, and working then. */
export async function taskersToAlert(task: {
  category: string;
  customerId: string;
  preferredTime: Date | null;
  point: Point | null;
}) {
  const applications = await db.taskerApplication.findMany({
    where: {
      categories: { has: task.category },
      userId: { not: task.customerId },
      user: { taskerStatus: 'APPROVED', deletedAt: null },
    },
    include: { user: { select: { lastLat: true, lastLng: true, lastLocatedAt: true } } },
  });
  const when = task.preferredTime ?? new Date();
  return applications
    .filter((a) => reach(a, a.user, task.point).ok && availableAt(a, when))
    .map((a) => a.userId);
}
