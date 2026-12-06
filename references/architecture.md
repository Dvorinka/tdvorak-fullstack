# Architecture Defaults

Single source of truth for system design unless explicitly overridden. Read before any backend/infra/API/DB decision.

## Stack

| Layer | Default | Alt (only if user asks) | Skill |
|---|---|---|---|
| Frontend | **React 19 + Vite + TS strict + Tailwind v4 + shadcn/ui** | SolidJS + Vite | `react-expert`, `vercel-react-best-practices` / `solidjs-expert` |
| UI primitives | Ark UI + shadcn/ui (React) / shadcn-solid (SolidJS) | - | `shadcn` |
| Backend | **Go + Gin**, `zap` or `slog` logging | Rust (only with clear perf/ML/ecosystem win) | `golang-pro`, `go-expert` / `rust-engineer` |
| DB | **PostgreSQL + sqlc + goose** | Handwritten `pgx/v5` when dynamic/complex SQL beats sqlc | `postgres-pro`, `neon-postgres`, `sql-pro`, `database-optimizer` |
| Cache | **DragonflyDB** (Redis-compatible, multi-threaded, drop-in) | Redis only if DragonflyDB blocked | `database-optimizer` |
| Auth | **Better Auth** (cookie sessions) | Neon Auth (user opts out of local) | `secure-code-guardian`, `security-reviewer` |
| API contract | **OpenAPI** -> generate TS client + types | - | `api-designer` |
| Infra | **Docker Compose** + Ployz/Dokploy/Traefik/Caddy; Cloudflare edge | - | `devops-engineer` |
| Desktop | **Wails** (Go+Web) | Tauri (Rust+Web, smaller footprint) | `wails`, `tauri-v2` |
| Mobile | **React Native + Expo** | - | `react-native-expert` |
| Mobile e2e | **Maestro** - YAML flows, `maestro test` CLI, MCP server | Playwright (web only) | - |
| Desktop e2e | **tauri-driver** + WebdriverIO (Tauri), **Playwright** (Electron) | - | - |
| GRC / compliance | **Probo** (self-hosted SOC2/ISO27001/GDPR, adopt on demand only) | - | - |
| TUI | **BubbleTea** (charmbracelet/bubbletea) | - | `cli-developer` |
| Design system | **Boneyard** (https://github.com/0xGF/boneyard) - everywhere | - | - |

**React is priority. SolidJS is secondary, only when user explicitly requests. Never mix in one project.**

All UIs must be responsive, support dark and light themes with persistence, and be accessibility-first.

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

- **Tailwind v4 (`@tailwindcss/vite`)**: CSS-first `@theme` tokens; keep light/dark theme state synced and persisted per user/account rather than purely transient toggles.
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

Never write Go backend code without first consulting the relevant skill.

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

## Stripe (if used)

- Always `stripe-kv-sync`. No custom/ad-hoc webhook handlers.
- Webhooks: verified + idempotent. Payment state KV-synced with backend storage.
- Reference: https://github.com/t3dotgg/stripe-recommendations

## Code Quality

Strict TS everywhere. Small focused functions, shallow nesting, early returns. Quality skills: `code-reviewer`, `desloppify`, `security-reviewer`, `security-audit`, `test-master`.

## TypeScript Evidence Rules (Oxlint + anti-slop)

Strict TS is the floor. Oxlint with a vendored, trimmed copy of `dmmulroy/anti-slop` enforces evidence preservation on TS/JS frontend layers only.

### Install approach
Vendor `src/` from `github.com/dmmulroy/anti-slop` into `tools/oxlint/anti-slop/`. Do not install as an npm dependency; own and trim the rules locally.

### Adopt (high-signal, align with strict TS + ponytail)
- `no-chained-type-assertions` - rejects `as X as Y`.
- `no-widen-then-assert` - rejects flows that widen known values then assert them back.
- `no-unsafe-dictionary-type` - rejects `Record<string, unknown>`, `{ [key: string]: object }`, and equivalents.
- `require-safety-comment-for-type-assertion` - requires `// SAFETY:` before every non-const assertion.
- `no-known-value-widening` - rejects explicit broad target types that discard known keys; use `satisfies`.

### Skip (dogmatic or low-value)
- `no-runtime-typeof`, `no-module-mocking` (adopt `no-module-mocking` only on greenfield), `no-object-parameters` / `no-unknown-parameters`, `no-shape-in-symbol-names`.

### Config sketch
```ts
import { defineConfig } from "oxlint";

export default defineConfig({
  ignorePatterns: [
    ".agent/**", ".agents/**", ".claude/**", ".codex/**", ".cursor/**",
    ".windsurf/**", "tools/oxlint/anti-slop/**",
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
