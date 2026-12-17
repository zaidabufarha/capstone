import { db } from './db.ts';

// Everyone starts as if they had 5 ratings of 4 stars, so one bad or great job
// moves the score a little instead of to 1.0 or 5.0.
const PRIOR = 4;
const WEIGHT = 5;
/** Below this many ratings the app shows "New" instead of a score. */
const SHOWN_FROM = 3;

export type RatingSummary = { score: number | null; count: number };
export type Ratings = Map<string, { asCustomer: RatingSummary; asTasker: RatingSummary }>;

/** Bayesian average, rounded to one decimal; null while too few to show. */
export const summarize = (sum: number, count: number): RatingSummary => ({
  count,
  score:
    count < SHOWN_FROM ? null : Math.round(((WEIGHT * PRIOR + sum) / (WEIGHT + count)) * 10) / 10,
});

/** Each user's score as a customer and as a tasker. */
export async function ratingsOf(userIds: (string | null)[]): Promise<Ratings> {
  const ids = [...new Set(userIds.filter((id): id is string => id !== null))];
  const rows = await db.rating.groupBy({
    by: ['rateeId', 'ofTasker'],
    where: { rateeId: { in: ids } },
    _sum: { stars: true },
    _count: true,
  });
  const result: Ratings = new Map(
    ids.map((id) => [id, { asCustomer: summarize(0, 0), asTasker: summarize(0, 0) }]),
  );
  for (const row of rows) {
    result.get(row.rateeId)![row.ofTasker ? 'asTasker' : 'asCustomer'] = summarize(
      row._sum.stars ?? 0,
      row._count,
    );
  }
  return result;
}
