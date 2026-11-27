// Starts a throwaway PostgreSQL, applies the migrations and runs the tests, so
// tests can never touch the real database.
import { execSync, spawn } from 'node:child_process';
import { rmSync } from 'node:fs';
import EmbeddedPostgres from 'embedded-postgres';

const port = 5499;
const databaseDir = '.test-db';
rmSync(databaseDir, { recursive: true, force: true });

const postgres = new EmbeddedPostgres({
  databaseDir,
  port,
  user: 'test',
  password: 'test',
  // Removed at the next start instead: Windows keeps it locked while stopping.
  persistent: true,
  // Windows would otherwise create the cluster in a non-UTF8 encoding.
  initdbFlags: ['--encoding=UTF8', '--locale=C'],
  onLog: () => {},
});

await postgres.initialise();
await postgres.start();
let status = 1;
try {
  await postgres.createDatabase('mashawir');
  const env = {
    ...process.env,
    DATABASE_URL: `postgresql://test:test@localhost:${port}/mashawir`,
  };
  execSync('npx prisma generate', { env, stdio: 'inherit' });
  execSync('npx prisma migrate deploy', { env, stdio: 'inherit' });
  // Not spawnSync: it would block the event loop that drains the database's logs.
  status = await new Promise<number>((resolve) => {
    spawn(process.execPath, ['--test', 'test/api.test.ts'], { env, stdio: 'inherit' })
      .on('exit', (code) => resolve(code ?? 1));
  });
} finally {
  await postgres.stop();
}
process.exit(status);
