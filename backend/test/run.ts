// Starts a throwaway PostgreSQL, applies the migrations and runs the tests, so
// tests can never touch the real database.
import { execSync, spawn } from 'node:child_process';
import { readdirSync, rmSync } from 'node:fs';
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
  // The default helper processes can outlive the tests on Windows and block the next run.
  postgresFlags: ['-c', 'io_method=sync'],
  onLog: () => {},
});

await postgres.initialise();
await postgres.start();
let status = 1;
try {
  execSync('npx prisma generate', { stdio: 'pipe' });
  status = 0;
  // A fresh database for each file, so they cannot affect each other.
  for (const file of readdirSync('test').filter((f) => f.endsWith('.test.ts'))) {
    const database = file.replace('.test.ts', '');
    await postgres.createDatabase(database);
    const env = {
      ...process.env,
      DATABASE_URL: `postgresql://test:test@localhost:${port}/${database}`,
    };
    execSync('npx prisma migrate deploy', { env, stdio: 'pipe' });
    // Not spawnSync: it would block the event loop that drains the database's logs.
    status ||= await new Promise<number>((resolve) => {
      spawn(process.execPath, ['--test', `test/${file}`], { env, stdio: 'inherit' })
        .on('exit', (code) => resolve(code ?? 1));
    });
  }
} finally {
  await postgres.stop();
}
process.exit(status);
