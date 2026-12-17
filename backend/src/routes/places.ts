import { Router } from 'express';
import { z } from 'zod';
import { requireAuth } from '../auth.ts';
import { db } from '../db.ts';
import { placeLocation, searchPlaces } from '../geo.ts';
import { parse } from '../validation.ts';

export const placeRoutes = Router();
placeRoutes.use(requireAuth);

const language = z.enum(['en', 'ar']).default('en');

/** Partner shops, each with the categories it can be picked for. */
placeRoutes.get('/businesses', async (_req, res) => {
  res.json(await db.business.findMany({ orderBy: [{ name: 'asc' }, { branch: 'asc' }] }));
});

/** Address suggestions for the pickup search box. */
placeRoutes.get('/search', async (req, res) => {
  const query = parse(
    z.object({ q: z.string().trim().min(1).max(100), lang: language }),
    req.query,
  );
  res.json(await searchPlaces(query.q, query.lang));
});

placeRoutes.get('/:id', async (req, res) => {
  const { lang } = parse(z.object({ lang: language }), req.query);
  const id = parse(z.string().regex(/^[\w-]{1,300}$/), req.params.id);
  res.json(await placeLocation(id, lang));
});
