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

/** Prices are in whole Jordanian dinars; `fields` marks which ones are required. */
export const categories = {
  exchange: {
    price: 5,
    fields: {
      place: true,
      item: true,
      replacement: true,
      ifUnavailable: true,
      pickupAddress: true,
      notes: false,
    },
  },
  repair: {
    price: 6,
    fields: {
      place: true,
      item: true,
      problem: true,
      pickupAddress: true,
      notes: false,
    },
  },
  findItem: {
    price: 4,
    fields: { place: true, item: true, ifUnavailable: true, notes: false },
  },
  custom: {
    price: 7,
    fields: {
      title: true,
      place: true,
      instructions: true,
      outcome: true,
      notes: false,
    },
  },
} satisfies Record<string, { price: number; fields: Record<string, boolean> }>;

export type Category = keyof typeof categories;
const categoryName = z.enum(Object.keys(categories) as [Category, ...Category[]]);

export const newTask = z
  .object({
    category: categoryName,
    details: z.record(z.string(), z.string().trim().max(1000)),
    preferredTime: z.iso.datetime({ offset: true }).nullish(),
  })
  .transform(({ category, details, preferredTime }, ctx) => {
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
    return { category, details: clean, preferredTime: time };
  });

const clockTime = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/);

export const application = z.object({
  contactPhone: phone,
  days: z.array(z.enum(['sat', 'sun', 'mon', 'tue', 'wed', 'thu', 'fri'])).min(1).max(7),
  fromTime: clockTime,
  toTime: clockTime,
  categories: z.array(categoryName).min(1).max(4),
  areas: text(200),
  notes: z.string().trim().max(500).default(''),
});

export const message = z.object({ text: text(1000) });

/** Parses untrusted input, turning failures into a 400 with a stable code. */
export function parse<T>(schema: z.ZodType<T>, input: unknown): T {
  const result = schema.safeParse(input ?? {});
  if (result.success) return result.data;
  const code = result.error.issues
    .map((issue) => issue.message)
    .find((m) => /^[A-Z_]+$/.test(m));
  throw new ApiError(400, code ?? 'INVALID_INPUT');
}
