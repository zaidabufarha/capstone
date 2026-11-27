import { app } from './app.ts';
import { seedAdmin } from './seed.ts';

await seedAdmin();

const port = Number(process.env.PORT ?? 3000);
app.listen(port, (error) => {
  if (error) throw error;
  console.log(`API listening on port ${port}`);
});
