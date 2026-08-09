Fastify's setErrorHandler must be registered before app.register() calls for route plugins, since plugins snapshot the parent's error handler at registration time (encapsulation model). Registering it after caused all EXSError throws inside orderRoutes/instrumentRoutes to silently fall through to Fastify's default serializer, producing wrong status codes. Fixed by moving setErrorHandler to the top of app.ts, before plugin registration

Read routes intermittently showing 2-4s response times (instruments/:symbol, portfolio/positions) — cause not yet diagnosed. Candidates: DB connection pool warmup per-request, missing indexes, Docker/Windows Postgres networking. Revisit before load testing or demo

aug/7th/26 2:30   
## Session: Instruments, Portfolio, Auth (Core), Route Guards

### Fastify error handler must be registered before route plugins
`app.setErrorHandler(...)` was being called after `app.register(orderRoutes)` /
`app.register(instrumentRoutes)`. Fastify's plugin encapsulation model means each
plugin snapshots the parent's error handler at the moment it's registered — not
dynamically afterward. Because the custom handler was set up *after* those
plugins booted, every `EXSError` thrown inside them silently fell through to
Fastify's default error serializer instead of our handler, producing wrong
status codes (e.g. `INSUFFICIENT_POSITION` returning 500 instead of 400,
`INSTRUMENT_NOT_FOUND` returning 500 instead of 404) despite the error class
and `HTTP_STATUS` map being correct.

**Fix:** moved `app.setErrorHandler(...)` to the top of `app.ts`, before any
`app.register()` calls. Confirmed fixed across both `orderRoutes` and
`instrumentRoutes` after the change.

**Takeaway:** any new plugin registered above the error handler in `app.ts`
will silently reintroduce this bug. Handler must always be first.

### Instruments module
- `GET /instruments` — list active instruments
- `GET /instruments/:symbol` — single instrument, 404 via `INSTRUMENT_NOT_FOUND`
- Deliberately static (DB-only), no live orderbook pricing yet. Kept
  decoupled from `providers/mock/` internals — future live bid/ask should be
  added via `providerRegistry.getProvider()`, matching the existing
  provider-agnostic pattern used elsewhere, not by importing MockAdapter
  directly.

### Portfolio module
- `GET /portfolio/positions` — positions joined with instrument symbol/name
- `GET /portfolio/transactions` — transaction history via `Wallet` relation
  join (`Transaction` has no direct `accountId`, only `walletId`)
- Originally accepted `accountId` as a query param (dev-only; flagged as an
  IDOR risk since nothing validated the caller owned that account). Retired
  in favor of JWT-based resolution once auth landed (see below).

### Auth module (core: register/login/JWT/guard)
- Password hashing: **bcryptjs**, not `bcrypt` or `argon2` — avoids native
  `node-gyp` compilation on Windows, consistent with the ioredis/Docker
  instability already seen this project. Same security properties as
  `bcrypt`, pure JS.
- **Design decision — single account per user (MVP):** `User` can have many
  `Account`s in the schema, but registration auto-provisions exactly one
  `Account` + one XAF `Wallet` (zero balances) at signup. JWT payload is
  `{ userId, accountId }`. Multi-account support (account switching, a real
  "list my accounts" endpoint) deferred — schema already supports it when
  needed.
- Registration wraps `User` + `Account` + `Wallet` creation in
  `prisma.$transaction` — prevents a `User` existing with no usable `Account`
  if wallet creation fails mid-way.
- Login uses unified error messaging ("Invalid phone number or password.")
  for both "no such user" and "wrong password" — deliberate, prevents phone
  number enumeration.
- `requireAuth` guard (`modules/auth/auth.guard.ts`) verifies the JWT via
  `request.jwtVerify()` and relies on `@fastify/jwt`'s automatic
  `request.user` decoration — no manual payload wiring needed.
- `accountNumber` generator in `auth.repository.ts` is a random placeholder
  — **not production-safe**, needs a proper sequential/checksummed scheme
  before launch.
- Refresh token flow (using existing `config.jwt.refreshExpiry`) not yet
  built — planned as a follow-up pass.

### Route guards wired into Portfolio + Orders
Both modules previously read `accountId` from client-supplied query
params/body — replaced with a single `resolveAccountId(request)` helper per
module that now reads `request.user.accountId` from the verified JWT
instead. Service/repository layers in both modules were untouched; this was
purely a routes-file change, confirming the isolation pattern worked as
designed. All order/portfolio requests now require a valid
`Authorization: Bearer <token>` header.

### Known open items (not blocking, tracked for later)
- `GET /auth/me` in `auth.routes.ts` is a throwaway route used to prove the
  guard in isolation — safe to remove or repurpose.
- Intermittent 2–4s response times observed on read routes (instrument
  detail lookup, portfolio positions) — root cause not diagnosed. Candidates:
  DB connection pool warmup per-request, missing indexes, Docker/Windows
  Postgres networking (same family of issue as the earlier ioredis problem).
  Revisit before load testing or any live demo.
- No deposit endpoint exists yet — newly registered accounts have a
  zero-balance wallet and can't be funded except via direct Prisma Studio
  edits. Needed before end-to-end testing a real fill on a fresh account.

registering second account
{
    "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VySWQiOiI1MDYxMTk1MC00ZTMyLTQ5ZDYtYWFmMy0wNzg2MzJjMDYzZmQiLCJhY2NvdW50SWQiOiIwNmM3YTU4ZC03ZjQxLTRkMzYtYjFkZi1lYTEwMDc3YTg4ZGEiLCJpYXQiOjE3ODYwNTA4NDEsImV4cCI6MTc4NjA1MTc0MX0.7he8XsXb06oGNBrUySSsJUd9VaCPAJ31X6DhjkEASWo",
    "userId": "50611950-4e32-49d6-aaf3-078632c063fd",
    "accountId": "06c7a58d-7f41-4d36-b1df-ea10077a88da"
}

login second account

eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VySWQiOiI1MDYxMTk1MC00ZTMyLTQ5ZDYtYWFmMy0wNzg2MzJjMDYzZmQiLCJhY2NvdW50SWQiOiIwNmM3YTU4ZC03ZjQxLTRkMzYtYjFkZi1lYTEwMDc3YTg4ZGEiLCJpYXQiOjE3ODYxMDk3MTksImV4cCI6MTc4NjExMDYxOX0.8m6CMhk4roMZanS3wKwjh-YE4j46LFn7OAOltKHwwjs
