// Push notifications through Firebase Cloud Messaging.
import { cert, initializeApp } from 'firebase-admin/app';
import { getMessaging } from 'firebase-admin/messaging';
import { db } from './db.ts';

const account = process.env.FIREBASE_SERVICE_ACCOUNT;
// Without the service account (tests, local runs) notifications are skipped.
const messaging = account
  ? getMessaging(initializeApp({ credential: cert(JSON.parse(account)) }))
  : null;

/** Title and default body, in the language each phone registered with. */
const texts = {
  offer: {
    en: ['New errand near you', 'Open it before someone else takes it.'],
    ar: ['مشوار جديد قريب منك', 'افتحه قبل أن يأخذه غيرك.'],
  },
  ACCEPTED: {
    en: ['Your request was accepted', 'A tasker is on it.'],
    ar: ['تم قبول طلبك', 'أحد المنفذين سيتولى طلبك.'],
  },
  IN_PROGRESS: {
    en: ['Work has started', 'Your tasker is on the way.'],
    ar: ['بدأ العمل', 'المنفذ في طريقه.'],
  },
  AWAITING_CONFIRMATION: {
    en: ['Your errand is done', 'Check the result and confirm.'],
    ar: ['تم إنجاز مشوارك', 'راجع النتيجة وأكّد.'],
  },
  COMPLETED: {
    en: ['Task completed', 'Rate how it went.'],
    ar: ['اكتملت المهمة', 'قيّم التجربة.'],
  },
  CANCELLED: {
    en: ['Task cancelled', 'This task will not go ahead.'],
    ar: ['أُلغيت المهمة', 'لن تتم هذه المهمة.'],
  },
  message: { en: ['New message', 'Photo'], ar: ['رسالة جديدة', 'صورة'] },
  APPROVED: {
    en: ['You are now a tasker', 'Offers near you will show up in Work.'],
    ar: ['أصبحت منفذاً', 'ستظهر العروض القريبة منك في العمل.'],
  },
  REJECTED: {
    en: ['Application not approved', 'You can apply again from Work.'],
    ar: ['لم تتم الموافقة على طلبك', 'يمكنك التقديم مجدداً من العمل.'],
  },
} as const;

export type PushKind = keyof typeof texts;

/**
 * Sends without waiting: a failed push must never fail the request that caused it.
 * `data.taskId` lets a tap open the task.
 */
export function notify(
  userIds: (string | null)[],
  kind: PushKind,
  data: Record<string, string> = {},
  body?: string,
) {
  const ids = userIds.filter((id): id is string => id !== null);
  if (!messaging || ids.length === 0) return;
  send(ids, kind, data, body).catch((error) => console.error('Push failed', error));
}

async function send(
  userIds: string[],
  kind: PushKind,
  data: Record<string, string>,
  body?: string,
) {
  const devices = await db.deviceToken.findMany({
    where: { session: { userId: { in: userIds }, expiresAt: { gt: new Date() } } },
  });
  for (const language of ['en', 'ar'] as const) {
    const tokens = devices.filter((d) => (d.language === 'ar') === (language === 'ar'));
    if (tokens.length === 0) continue;
    const [title, defaultBody] = texts[kind][language];
    const result = await messaging!.sendEachForMulticast({
      // Firebase Installation IDs: what the app's register() hands out.
      fids: tokens.map((d) => d.token),
      notification: { title, body: body ?? defaultBody },
      data: { kind, ...data },
      // Heads-up display needs the high-importance channel the app creates.
      android: { priority: 'high', notification: { channelId: 'alerts' } },
    });
    const gone = tokens.filter((_, i) =>
      /registration-token-not-registered|invalid-registration-token/.test(
        result.responses[i]?.error?.code ?? '',
      ),
    );
    if (gone.length) {
      await db.deviceToken.deleteMany({ where: { token: { in: gone.map((d) => d.token) } } });
    }
  }
}

/** Tells the customer and/or tasker of a task that its status changed. */
export async function notifyStatus(
  taskId: string,
  status: 'ACCEPTED' | 'IN_PROGRESS' | 'AWAITING_CONFIRMATION' | 'COMPLETED' | 'CANCELLED',
  to: 'customer' | 'tasker' | 'both',
) {
  if (!messaging) return;
  const task = await db.task.findUnique({
    where: { id: taskId },
    select: { customerId: true, taskerId: true },
  });
  if (!task) return;
  notify(
    [to !== 'tasker' ? task.customerId : null, to !== 'customer' ? task.taskerId : null],
    status,
    { taskId },
  );
}
