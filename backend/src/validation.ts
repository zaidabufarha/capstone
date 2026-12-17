import { z } from 'zod';
import { ApiError } from './errors.ts';

/** Accepts 07XXXXXXXX, 7XXXXXXXX, +962..., 00962...; returns +9627XXXXXXXX or null. */
export function normalizeJordanPhone(input: string): string | null {
  const digits = input
    // Arabic keyboards may type Arabic-Indic digits.
    .replace(/[٠-٩]/g, (d) => String(d.charCodeAt(0) - 0x0660))
    .replace(/[\s()-]/g, '');
  const match = /^(?:\+962|00962|962|0)?(7[789]\d{7})$/.exec(digits);
  return match ? `+962${match[1]}` : null;
}

const text = (max: number) => z.string().trim().min(1).max(max);

export const phone = z.string().transform((value, ctx) => {
  const normalized = normalizeJordanPhone(value);
  if (normalized) return normalized;
  ctx.addIssue({ code: 'custom', message: 'INVALID_PHONE' });
  return z.NEVER;
});

export const password = z.string().min(8, 'WEAK_PASSWORD').max(128);
export const name = text(60);

/**
 * `price` is the base in whole dinars; tasks with a pickup add 0.25 JD per km of
 * the round trip. `fields` marks which details are required. Every category but
 * custom names a partner business instead of typing a place.
 */
export const categories = {
  exchange: {
    price: 5,
    business: true,
    pickup: true,
    fields: { item: true, replacement: true, ifUnavailable: true, pickupAddress: true, notes: false },
  },
  repair: {
    price: 6,
    business: true,
    pickup: true,
    fields: { item: true, problem: true, pickupAddress: true, notes: false },
  },
  findItem: {
    price: 4,
    business: true,
    pickup: false,
    fields: { item: true, ifUnavailable: true, notes: false },
  },
  custom: {
    price: 7,
    business: false,
    pickup: false,
    fields: { title: true, place: true, instructions: true, outcome: true, notes: false },
  },
} satisfies Record<
  string,
  { price: number; business: boolean; pickup: boolean; fields: Record<string, boolean> }
>;

export type Category = keyof typeof categories;
const categoryName = z.enum(Object.keys(categories) as [Category, ...Category[]]);

export const point = z.object({
  lat: z.number().min(-90).max(90),
  lng: z.number().min(-180).max(180),
});
export type Point = z.infer<typeof point>;

const place = {
  category: categoryName,
  businessId: z.string().max(100).nullish(),
  pickup: point.nullish(),
};

/** Keeps the business and pickup only where the category uses them. */
function checkPlace(
  {
    category,
    businessId,
    pickup,
  }: { category: Category; businessId?: string | null; pickup?: Point | null },
  ctx: z.RefinementCtx,
) {
  const rules = categories[category];
  if ((rules.business && !businessId) || (rules.pickup && !pickup)) {
    ctx.addIssue({ code: 'custom', message: 'MISSING_FIELD' });
  }
  return {
    businessId: rules.business ? (businessId ?? null) : null,
    pickup: rules.pickup ? (pickup ?? null) : null,
  };
}

export const quote = z
  .object(place)
  .transform((body, ctx) => ({ category: body.category, ...checkPlace(body, ctx) }));

export const newTask = z
  .object({
    ...place,
    details: z.record(z.string(), z.string().trim().max(1000)),
    preferredTime: z.iso.datetime({ offset: true }).nullish(),
  })
  .transform((body, ctx) => {
    const { category, details, preferredTime } = body;
    const clean: Record<string, string> = {};
    for (const [field, isRequired] of Object.entries(categories[category].fields)) {
      if (details[field]) clean[field] = details[field];
      else if (isRequired) ctx.addIssue({ code: 'custom', message: 'MISSING_FIELD' });
    }
    const time = preferredTime ? new Date(preferredTime) : null;
    // A few minutes of slack for slow networks and phone clocks.
    if (time && time.getTime() < Date.now() - 5 * 60_000) {
      ctx.addIssue({ code: 'custom', message: 'TIME_IN_PAST' });
    }
    return { category, details: clean, preferredTime: time, ...checkPlace(body, ctx) };
  });

const clockTime = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/);

/** What a tasker can change at any time from settings. */
const workBase = z.object({
  contactPhone: phone,
  days: z.array(z.enum(['sat', 'sun', 'mon', 'tue', 'wed', 'thu', 'fri'])).min(1).max(7),
  fromTime: clockTime,
  toTime: clockTime,
  categories: z.array(categoryName).min(1).max(4),
  home: point.nullable(),
  followMe: z.boolean(),
  followInBackground: z.boolean(),
  radiusKm: z.number().int().min(1).max(30),
  notes: z.string().trim().max(500).default(''),
});

// Matching needs somewhere to measure from.
const hasArea = (body: { home: unknown; followMe: boolean }) =>
  body.home !== null || body.followMe;

export const workSettings = workBase.refine(hasArea, { message: 'NO_AREA' });

/** A first application, or a new one after a rejection, with ID photos. */
export const application = workBase
  .extend({ idFrontId: z.uuid(), idBackId: z.uuid(), selfieId: z.uuid() })
  .refine(hasArea, { message: 'NO_AREA' });

export const message = z.object({ text: text(1000) });

export const chatMessage = z
  .object({ text: z.string().trim().max(1000).optional(), imageId: z.uuid().optional() })
  .refine((m) => m.text || m.imageId, { message: 'MISSING_FIELD' });

export const rating = z.object({ stars: z.number().int().min(1).max(5) });

/** Parses untrusted input, turning failures into a 400 with a stable code. */
export function parse<T>(schema: z.ZodType<T>, input: unknown): T {
  const result = schema.safeParse(input ?? {});
  if (result.success) return result.data;
  const code = result.error.issues
    .map((issue) => issue.message)
    .find((m) => /^[A-Z_]+$/.test(m));
  throw new ApiError(400, code ?? 'INVALID_INPUT');
}
