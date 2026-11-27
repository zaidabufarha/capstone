import { existsSync, readFileSync } from 'node:fs';
import { PrismaPg } from '@prisma/adapter-pg';
import { PrismaClient } from './generated/prisma/client.ts';

function connect() {
  const url = new URL(required('DATABASE_URL'));
  const useTls = url.searchParams.has('sslmode');
  // pg would let sslmode override the ssl option below.
  url.searchParams.delete('sslmode');

  const caFile = new URL('../ca.pem', import.meta.url);
  const ca =
    process.env.DATABASE_CA ??
    (existsSync(caFile) ? readFileSync(caFile, 'utf8') : undefined);
  if (useTls && !ca) {
    console.warn(
      'Database connection is encrypted but the server is not verified. Set DATABASE_CA.',
    );
  }

  return new PrismaClient({
    adapter: new PrismaPg({
      connectionString: url.toString(),
      ssl: useTls ? (ca ? { ca } : { rejectUnauthorized: false }) : false,
      // Free database plans allow only a few connections.
      max: 5,
    }),
  });
}

function required(name: string) {
  const value = process.env[name];
  if (!value) throw new Error(`Missing environment variable ${name}`);
  return value;
}

export const db = connect();
