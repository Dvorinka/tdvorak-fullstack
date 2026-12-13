# Architecture Defaults

Single source of truth for TDvorak greenfield/scaffolded system design unless explicitly overridden; existing repositories keep their established conventions unless migration is approved. Read before any backend/infra/API/DB decision. Private machine/service entries (such as Ployz, Dokploy, Cloudflare, or self-hosted control planes) are conditional preferences when already available and authorized, never prerequisites for ordinary code work.

## Stack

| Layer | Default | Alt (only if user asks) | Skill |
|---|---|---|---|
| Frontend | **React 19 + Vite + TS strict + Tailwind v4 + shadcn/ui** | SolidJS + Vite | `react-expert`, `vercel-react-best-practices` / `solidjs-expert` |
| UI primitives | **shadcn/ui** (React; explicit shadcn base - Base UI default or Radix per repo/preset; standalone Ark UI only for non-shadcn headless primitives) / **shadcn-solid** or **Ark UI** (SolidJS) | - | `shadcn` |
| Backend | **Go + Gin**, `zap` or `slog` logging | Rust (only with clear perf/ML/ecosystem win) | `golang-pro`, `go-expert` / `rust-engineer` |
| DB | **PostgreSQL + sqlc + goose** | Handwritten `pgx/v5` when dynamic/complex SQL beats sqlc | `postgres-pro`, `neon-postgres`, `sql-pro`, `database-optimizer` |
| Cache | **DragonflyDB** primary (Redis-compatible, multi-threaded, drop-in) | Redis only if Dragonfly lacks a needed module | `database-optimizer` |
| Auth | **Better Auth** (cookie sessions; TS auth edge with Go session verification, or Go-native cookie sessions for single-binary Go apps) | Neon Auth only if opted out of local | `secure-code-guardian`, `security-reviewer` |
| Billing | `stripe-kv-sync` + `t3dotgg/stripe-recommendations` (Stripe authoritative, KV normalized cache; TS billing edge sole KV writer in split mode, or Go-native equivalent; never ad-hoc) | - | `stripe-kv-sync` |
| API contract | **OpenAPI** -> generate TS client + types | - | `api-designer` |
| Infra | **Docker Compose** + Ployz/Dokploy/Traefik/Caddy; Cloudflare edge | - | `devops-engineer` |
| Desktop | **Wails** (Go+Web) | Tauri (Rust+Web, smaller footprint) | `wails`, `tauri-v2` |
| Mobile | **React Native + Expo** | - | `react-native-expert` |
| Mobile e2e | **Maestro** - YAML flows, `maestro test` CLI, MCP server | Playwright (web only) | - |
| Desktop e2e | **tauri-driver** + WebdriverIO (Tauri), **Playwright** (Electron) | - | - |
| GRC / compliance | **Probo** (self-hosted SOC2/ISO27001/GDPR, adopt on demand only) | - | - |
| TUI | **BubbleTea** (charmbracelet/bubbletea) | - | `cli-developer` |
| Skeletons / UI | **Boneyard** (https://github.com/0xGF/boneyard) - greenfield/scaffolded UIs | - | - |

**React is priority. SolidJS is secondary, only when user explicitly requests. Never mix in one project.**

New TDvorak UIs must be responsive, accessibility-first, and support dark and light themes with persistence unless the surface intentionally ships a single theme.

## Monorepo Layout & Single-Binary Pattern

```
/apps
  /web              # React 19 + Vite + Tailwind v4
  /api              # Go + Gin (or single-binary embedding built web dist/)
/packages
  /api-client       # generated from OpenAPI
  /shared-types
/infra
  docker-compose.yml
```

Rules: strict frontend/backend separation. Single-binary Go services embedding the compiled frontend via `embed.FS` are encouraged when deployment simplicity wins (e.g., Dash, Tock, KERN, Runway).

## Frontend Patterns

- **Tailwind v4 (`@tailwindcss/vite`)**: CSS-first `@theme` tokens; keep light/dark theme state durable rather than purely transient: local persistence is enough for accountless/local apps; per-user/account sync applies when account sync exists or is requested.
- **TanStack Query overlap hazard**: a mutation launched via `mutate()` drops its component observer callback (`onSuccess`/`onError`) if the component unmounts before settlement; use `mutateAsync()` in a parent/page handler or move cache invalidation/toast triggers into the hook/queryClient layer when navigating or closing drawers immediately.

## Go Skill Routing (MUST consult before writing Go)

| Scenario | Invoke |
|---|---|
| New Go API service | `golang-pro` |
| Concurrency / goroutines / channels | `golang-pro` |
| Performance / benchmark / pprof | `golang-pro` |
| gRPC service | `golang-pro` |
| DB integration in Go | `golang-pro` + `postgres-pro` |
| CLI tool / stdlib-heavy | `go-expert` |
| Testing / table-driven / mocking | `go-expert` |

Consult the relevant Go skill when available before writing non-trivial Go backend code.

## Backend Principles

- Small, explicit packages. No magic abstractions. Separate routing, business logic, data access. Context propagation, structured logging (`slog`/`zap`), CGO-free builds by default.
- **Postgres-as-queue (`FOR UPDATE SKIP LOCKED`)**: prefer transactional Postgres job queues over extra queue brokers unless throughput demands external queueing.
- **Small `/tmp` tmpfs guard**: set `GOTMPDIR=$PWD/.cache/go-tmp` (or `$HOME/.cache/gotmp`) in `justfile` / test wrappers so cgo and linkers do not exhaust `/tmp`.

## API Contract Rules

- OpenAPI is the single source of truth.
- Generate TS client, shared types, and request helpers (`check:generated` CI gate catches drift).
- Never manually duplicate API types in frontend.

## DB Rules

- All schema changes via versioned goose migrations. Never mutate production schema manually.
- Use `sqlc` by default or clean typed `pgx/v5` repositories when queries are highly dynamic. See `references/go-dbtest.md` before writing DB tests.

## Cache Rules (DragonflyDB)

- Default cache layer: **DragonflyDB** (Redis-compatible, multi-threaded). Prefer over Redis unless blocked on a missing module.
- Never cache sensitive data unencrypted or leak cross-tenant keys.

## Auth & Billing Boundary (Go + TS)

Better Auth and `stripe-kv-sync` are TypeScript-first. Stripe is the authoritative upstream source of truth and KV is a normalized subscription cache (`syncStripeDataToKV`). In a Go + Gin stack, establish one explicit runtime boundary before coding (confirm with the user if unspecified; never improvise ad-hoc session or webhook handlers):

- **TS auth/billing edge (default when adopting Better Auth / `stripe-kv-sync` directly):** run a dedicated TypeScript BFF/edge service as the sole KV writer for Better Auth and `stripe-kv-sync`. Go verifies signed session cookies/JWTs or introspects session state and reads normalized billing state from KV; on KV miss or staleness, Go calls only an authenticated internal or user-bound TS billing edge sync endpoint, re-reads fresh KV state, and fails closed for paid gates if fresh authoritative state cannot be produced (never calling Stripe directly).
- **Single-binary Go alternative (`embed.FS` services):** implement cookie-session auth and the same `t3dotgg/stripe-recommendations` `syncStripeDataToKV` contract natively in Go (Stripe authoritative, Go service sole KV writer, pre-create Stripe customer, map `userId -> customerId`, sync full Stripe state into KV on checkout success and verified idempotent webhooks, fail closed for paid gates on sync failure).
- Reference: https://github.com/t3dotgg/stripe-recommendations

## Code Quality

Strict TS everywhere. Small focused functions, shallow nesting, early returns. Quality skills: `code-reviewer`, `desloppify`, `security-reviewer`, `security-audit`, `test-master`.

## TypeScript Evidence Rules (Oxlint + anti-slop)

Strict TS is the floor. Oxlint with a vendored, trimmed copy of `dmmulroy/anti-slop` enforces evidence preservation on TS/JS frontend layers only.

### Install approach
Vendor `src/` from `github.com/dmmulroy/anti-slop` into `tools/oxlint/anti-slop/`. Do not install as an npm dependency; own and trim the rules locally. Commit `tools/oxlint/anti-slop/UPSTREAM` recording the upstream repo URL, pinned commit SHA, license, and sync date; review every upstream update diff before landing.

### Adopt (high-signal, align with strict TS + ponytail)
- `no-chained-type-assertions` - rejects `as X as Y`.
- `no-widen-then-assert` - rejects flows that widen known values then assert them back.
- `no-unsafe-dictionary-type` - rejects `Record<string, unknown>`, `{ [key: string]: object }`, and equivalents.
- `require-safety-comment-for-type-assertion` - requires `// SAFETY:` before every non-const assertion.
- `no-known-value-widening` - rejects explicit broad target types that discard known keys; use `satisfies`.

### Conditional adopt (greenfield only)
- `no-module-mocking` - adopt on greenfield frontends only; skip on legacy retrofits.

### Skip (dogmatic or low-value)
- `no-runtime-typeof`, `no-object-parameters` / `no-unknown-parameters`, `no-shape-in-symbol-names`.

### Config sketch

Place this config in the frontend package. Do not apply it repo-wide unless backend/edge TypeScript intentionally opts in.

```ts
import { defineConfig } from "oxlint";

export default defineConfig({
  ignorePatterns: [
    ".agent/**", ".agents/**", ".claude/**", ".codex/**", ".cursor/**",
    ".devin/**", ".windsurf/**", "tools/oxlint/anti-slop/**",
  ],
  jsPlugins: [
    { name: "anti-slop", specifier: "./tools/oxlint/anti-slop/index.ts" },
  ],
  rules: {
    "anti-slop/no-chained-type-assertions": "error",
    "anti-slop/no-widen-then-assert": "error",
    "anti-slop/no-unsafe-dictionary-type": "error",
    "anti-slop/require-safety-comment-for-type-assertion": "error",
    "anti-slop/no-known-value-widening": "error",
  },
});
```

Adopt on greenfield frontends only; do not retrofit onto legacy repos where rule churn dwarfs benefit. For full gate setup, see `references/toolchain.md`.
