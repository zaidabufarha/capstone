import { publicUser } from './auth.ts';
import { db } from './db.ts';
import type { User } from './generated/prisma/client.ts';
import { ratingsOf } from './ratings.ts';

/** The signed-in user as the app sees them: their own scores and work settings. */
export async function account(user: User) {
  const [application, ratings] = await Promise.all([
    db.taskerApplication.findUnique({ where: { userId: user.id } }),
    ratingsOf([user.id]),
  ]);
  return {
    ...publicUser(user),
    ratings: ratings.get(user.id),
    work: application && {
      contactPhone: application.contactPhone,
      days: application.days,
      fromTime: application.fromTime,
      toTime: application.toTime,
      categories: application.categories,
      home:
        application.homeLat === null || application.homeLng === null
          ? null
          : { lat: application.homeLat, lng: application.homeLng },
      followMe: application.followMe,
      followInBackground: application.followInBackground,
      radiusKm: application.radiusKm,
      notes: application.notes,
    },
  };
}
