# Mashawir (prototype)

Mobile app for delegating everyday errands in Amman: a Flutter app and an Express + Prisma + PostgreSQL server. The name is a placeholder.

## Structure

```
lib/domain         entities and repository interfaces (plain Dart)
lib/data           HTTP implementations of the repositories, secure storage
lib/presentation   Bloc, screens, widgets
lib/l10n           English and Arabic text (edit the .arb files)
backend/           API server (TypeScript, run directly by Node 24+)
render.yaml        hosting setup for Render
```

`data` and `presentation` depend on `domain`; `lib/main.dart` connects them.

## Server

```
cd backend
npm install
copy .env.example .env      # then fill it in
npm run build               # creates the database client and tables
npm run dev                 # http://localhost:3000
npm test                    # uses a temporary local PostgreSQL, never your database
npm run typecheck
```

`npm run build` and `npm run dev` use whatever database `.env` points at, including the live one.

After changing `prisma/schema.prisma`, create a migration with `npx prisma migrate dev --name what-changed` against a development database. If it contains `CREATE SCHEMA`, delete that line: a database login without extra rights cannot run it.

The edge-case checklist is the test names in `backend/test/edge.test.ts`.

### Hosting

1. Aiven: create a free PostgreSQL service in Europe. Copy its Service URI and CA certificate.
2. Render: New > Blueprint > this repository. Enter `DATABASE_URL`, `ADMIN_PHONE`, `ADMIN_PASSWORD` and `DATABASE_CA`.
3. Check `https://<your-service>.onrender.com/health`.

The free service sleeps after 15 idle minutes and takes about a minute to wake.

## App

Point the app at a server with `API_URL`:

```
flutter run --release --dart-define=API_URL=https://<your-service>.onrender.com
```

VS Code's run button already points at the deployed server (`.vscode/launch.json`).

Against a server on this PC, with the phone on USB (debug builds only, as it is plain HTTP):

```
adb reverse tcp:3000 tcp:3000
flutter run
```

Check with `flutter analyze` and `flutter test`.

Maps, push notifications and error reports need the keys below. Without them the app still runs: maps are blank, there is no push, and errors are not reported.

## Keys and accounts

Do these once. Nothing here costs money at prototype scale, but Google needs a card on file.

### Google Maps

1. Open https://console.cloud.google.com, create a project called Mashawir, and link a billing account (Billing in the menu).
2. APIs & Services > Library: enable **Maps SDK for Android**, **Places API (New)** and **Routes API**.
3. Get the app's fingerprint: `cd android` then `./gradlew signingReport`, and copy the SHA1 line of the `debug` variant.
4. APIs & Services > Credentials > Create credentials > API key. Name it "app". Under Application restrictions pick Android apps and add package `com.mashawir.capstone` with that SHA1. Under API restrictions pick Maps SDK for Android only. Save.
5. Put it in `android/local.properties` (not committed): `MAPS_API_KEY=AIza...`
6. Create a second API key named "server". Leave Application restrictions at None (Render has no fixed address on the free plan). Under API restrictions pick Places API (New) and Routes API. Save; this one goes to Render below.
7. Billing > Budgets & alerts: create a budget of 1 USD with email alerts, so any surprise shows up early. The free monthly allowance covers about 10,000 address searches and 10,000 price quotes.

### Firebase (push notifications)

1. Open https://console.firebase.google.com > Create a project, and choose the existing Google Cloud project Mashawir. Analytics is not needed.
2. Project overview > Add app > Android. Package name `com.mashawir.capstone`. Download `google-services.json` into `android/app/`. It is safe to commit; skip the remaining wizard steps.
3. Project settings > Service accounts > Generate new private key. This JSON file is a secret: never commit it. Its whole content goes to Render below.

### Sentry (error reports)

1. Sign up at https://sentry.io (the free plan is enough).
2. Create a project with platform **Express**, named mashawir-api. Copy its DSN; it goes to Render below.
3. Create a project with platform **Flutter**, named mashawir-app. Copy its DSN and add it to the run command, or to `toolArgs` in `.vscode/launch.json`: `--dart-define=SENTRY_DSN=https://...`

### Render

Dashboard > mashawir-api > Environment > add these, then save (it redeploys):

- `GOOGLE_MAPS_SERVER_KEY`: the "server" key
- `FIREBASE_SERVICE_ACCOUNT`: the whole service account JSON, pasted as is
- `SENTRY_DSN`: the Express project's DSN

## Try the flow

1. Create two accounts. The verification code is always `123456`.
2. Account A: **Work** > **Become a tasker**.
3. Log in as the admin: approve account A.
4. Account B: create a request, picking a partner shop and a pickup pin.
5. Account A: accept it under **Work** (a new offer opens full screen if it is within A's hours and area), chat, start it, mark it done.
6. Account B: confirm completion and rate the tasker; A rates B. Either side can report a problem.
7. Admin: resolve reports, and see every task under **Jobs**.

## Rules

- Customers can cancel a request until the tasker starts work. Admins can cancel any unfinished task, or mark one completed if the customer never confirms.
- Accounts cannot be deleted during an active task. Deleting removes open requests. If the account ever shared an accepted task, admins keep its name, number and task records; otherwise name and number are erased. The number can register again as a separate account.

## Not built yet

Real SMS codes, password reset, login rate limiting, changing phone number, payments and deposits, partner interface, creating more admins. Partner shop locations in the seed are approximate.
