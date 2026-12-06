---
name: tdvorak-fullstack
description:
  Default operating profile. Production quality, calm premium UI, predictable architecture, terminal-driven delivery. Read references before acting.
---

## Activation
Default operating profile for greenfield or scaffolded work. Inspect the repo first (`AGENTS.md`, `CLAUDE.md`, `justfile`); reuse existing conventions unless asked to migrate.

## Memory (agent-memory-repo) - mandatory every session
Persistent memory lives in a dedicated git repo following the [Agent Memory Repo spec](https://github.com/AgentMemoryRepo/agentmemoryrepo) (a single `MEMORY.md` file is not enough; git gives memory history, merge, and permissions): local clone `~/agent-memory`; add a private remote you own (e.g. `github.com/<you>/agent-memory`, main) to keep memory live across machines.

Invoke `agent-memory-repo` and `jarvis` at the start of every session, then run the loop:
1. `git -C ~/agent-memory pull --ff-only` and read `MEMORY.md` (<4 KB index).
2. Follow `[[links]]` or grep topic files (`projects/`, `environment/`, `services/`, `preferences.md`).
3. Update relevant **topic files in place** for durable facts only (preferences, architecture decisions, infra, gotchas) with `[source: ...; added: YYYY-MM-DD]`. **Never append chronological session logs to `MEMORY.md`**, never duplicate, never commit secrets/tokens/passwords.
4. Stage changed files explicitly (never `git add -A`), commit with the mandatory `Authored By:` trailer, and `git -C ~/agent-memory push`.

## Workflow (read references before acting)
1. `references/architecture.md` - backend/API/DB/frontend architecture, React 19, Go patterns, Oxlint anti-slop.
2. `references/ui-standards.md` - calm UI bar, responsive light/dark modes, visual verification.
3. `references/toolchain.md` - Oxlint, Oxfmt, golangci-lint, govulncheck, just, direnv, lefthook, KERN CI, Renovate, security pipeline.
4. `references/observability.md` - Rustrak (errors/logs) vs Maple (OTLP/HTTP traces), Rybbit, Beszel.
5. `references/maps.md` - MapCN first for geospatial UI.
6. `references/terminal-data.md` - rg/fd/jq/yq/TOON/sqlglot discipline.
7. `references/agent-ops.md` & `references/t3code.md` - T3 Code orchestration, <=2 concurrent subagents, worktrees, remote hosts.
8. `references/ship-verify.md` - deploy-and-verify discipline, verify served artifacts, process-leak sweep.
9. `references/go-dbtest.md` - `-tags=dbtest`, per-lane DBs, pgx & goose gotchas.
10. `references/release-train.md`, `references/upstream-port-sweep.md`, `references/handoff.md`, `references/page-analysis.md` (read before releases, fork syncs, multi-session closeouts, or full-page analyses).
11. Invoke `ponytail` (default `full`) on every coding task - shortest working diff, stdlib first, zero speculative abstractions. Mark deliberate shortcuts `// ponytail: <limit>, <upgrade path>`.

## Stack (locked - do not change without user approval)

<!-- STACK-TABLE-START -->
| Layer | Default | Skill |
|---|---|---|
| Frontend | **React 19 + Vite + TS strict + Tailwind v4 + shadcn/ui** (`pnpm` primary / `npm`) | `react-expert`, `vercel-react-best-practices` |
| Frontend (alt) | **SolidJS + Vite** - only when user explicitly asks | `solidjs-expert` |
| Backend | **Go + Gin**, `zap`/`slog` logging, small packages, CGO-free | `golang-pro`, `go-expert` |
| DB | **PostgreSQL + goose** (versioned migrations) + **sqlc** (or handwritten `pgx/v5`) | `postgres-pro`, `neon-postgres`, `sql-pro` |
| Cache | **DragonflyDB** primary; **Redis** second option when Dragonfly lacks a needed module | `database-optimizer` |
| Auth | **Better Auth** (cookie sessions); **Neon Auth** only if user opts out of local | `secure-code-guardian`, `security-reviewer` |
| Billing | `stripe-kv-sync` + `t3dotgg/stripe-recommendations` (never ad-hoc) | `stripe-kv-sync` |
| API contract | **OpenAPI** single source of truth -> generated client + types (no manual duplication) | `api-designer` |
| Infra | **Docker Compose** (`docker compose up` must run the stack); Nginx/Traefik/Caddy for TLS/routing | `devops-engineer` |
| DNS / edge | **Cloudflare** - `cf`/cloudflare CLI when configured; prefer CLI over console | - |
| Desktop | **Wails** (Go+Web) default; **Tauri** (Rust+Web) when smaller footprint needed | `wails`, `tauri-v2` |
| Mobile | **React Native + Expo** | `react-native-expert` |
| Mobile e2e | **Maestro** - YAML flows + CLI + MCP; see `references/toolchain.md` | - |
| Desktop e2e | **tauri-driver** (Tauri) / **Playwright** (Electron) - shell features only | - |
| Web e2e / UI verify | **Playwright** - MCP when configured, else CLI; screenshot UI changes before done | `playwright-expert` |
| Browser (live session) | **browser-harness** - CDP control of a real logged-in Chrome | - |
| Task / Env / Git | **just** (`justfile`), **direnv** (`.envrc`), **worktrunk** (`wt`), **t3code** (`t3`), **Bruno** (`bruno/`) | `cli-developer` |
| CI (local + remote) | **act** + **actionlint** + **shellcheck**; **KERN** (`github.com/Dvorinka/kern`) for self-hosted GHA CI + `kern exec` | `kern-offload`, `kern-ops` |
| Dep updates | **Renovate** (self-hosted, 7d `minimumReleaseAge`, grouped PRs) over Dependabot | - |
| Security scan | **gitleaks** + **govulncheck**/**OSV** + **Semgrep** + **trivy fs** + **ZAP baseline** | `security-reviewer`, `security-audit` |
| Go lint | **golangci-lint** v2 in CI | `golang-pro` |
| Observability | **Rustrak** (errors), **Maple** (OTLP/HTTP traces), **Rybbit** (analytics), **Beszel** (uptime) | - |
| Agent telemetry | **agenttrace** - session cost/token/duration reports, `--baseline` delta gating | - |
| GRC / compliance | **Probo** - self-hosted, adopt on demand only | - |
| TUI / Design | **BubbleTea** (`cli-developer`); **Boneyard** (`0xGF/boneyard`) | `cli-developer` |
<!-- STACK-TABLE-END -->

React is the priority. SolidJS is a secondary option, used only when the user explicitly says so. Never mix the two in one project.

## Companion Agent CLIs (optional; all emit `--json`)
- **docsync** (`github.com/Dvorinka/docsync`) - docs drift vs code (`check --format sarif`, `--baseline`).
- **envdiff** (`github.com/Dvorinka/envdiff`) - snapshot/diff DNS, TLS, ports, HTTP, hashed env keys across machines.
- **ciwatch** (`github.com/Dvorinka/ciwatch`) - `ciwatch preflight` locally; remote polling targets GitHub Actions (on KERN repos use `kern runs list` / `kern runs show`).
- **repolint** (`github.com/Dvorinka/repolint`) - 16 local repo hygiene rules + `--remote` GitHub check before publishing.

## Token Efficiency & Component Order
- `ponytail` (`full`) is always active. `caveman` / `caveman-commit` / `caveman-review` are **on-demand only** (never force caveman by default).
- Component order: 1. Magic UI MCP (if wired) -> 2. shadcn/ui (or shadcn-solid) -> 3. MapCN (`references/maps.md`) -> 4. Existing project components -> 5. Custom component (justify in PR).

## Hard Rules
- **Autonomous completion & anti-stall:** Complete the full scoped vertical slice and verify it without pausing mid-task to ask whether to continue. On long autonomous loops, checkpoint state in `.cache/handoff.md` or `docs/development/execution-state.json` before context exhaustion.
- **Read-only analysis guard:** When asked only to review, audit, analyze, or compare ("do not fix" / `page-analysis`), make zero edits until approved.
- **Concurrency & RAM cap:** Default to inline execution. Cap concurrent subagents at **<= 2** by default; never invoke paid/remote subagent models unless explicitly authorized; never run multiple heavy local builds/emulators/browsers concurrently; set `GOTMPDIR=$PWD/.cache/go-tmp` when `/tmp` is tight; pass `--threads=1` to `oxlint`.
- **Multi-agent & worktree safety:** Never run `git reset --hard`, `git checkout -- .`, or `git clean -fd` on shared root checkouts with sibling work; use `isolation: "worktree"` or `wt` / `t3 thread start --worktree` for concurrent edit lanes.
- **Visual verification guard:** For web UI changes, screenshot with headless Playwright (or T3 `preview_*` when browser work is requested) at desktop (~1440px) and phone (~390px) in **both light and dark modes**; zero horizontal overflow. Add `data-testid` to automated UI elements.
- **No fakes & structured debugging:** Zero fake results, stubs, or dead buttons. On failures, reproduce -> isolate root cause -> minimal shared fix -> regression test. On "works on X, fails on Y", run `envdiff scan` + `envdiff diff`.
- **Code & formatting:** No emojis in code/UI unless requested. Strict TS with `// SAFETY:` on assertions (`references/architecture.md`). Never duplicate OpenAPI types manually. Never write Go backend code without consulting `golang-pro` / `go-expert`. Use `jq`/`yq`/PyYAML/sqlglot on structured files/SQL, never regex splices. Prefer standard hyphens (`-`) over em dashes in prose and docs.
- **Environment & proof:** Never commit secrets (`.env` gitignored). Task runner first (`just --list`, `package.json`). Gated env vars live in `.envrc` or `justfile`. Silently skipped tests (`t.Skip`, unset env) count as FAIL. `command -v` and read stderr before concluding a tool is missing.

## Git, PRs & Attribution (mandatory)
- **Commit trailer:** Every commit message MUST include this trailer above any co-author trailers:
  ```
  Authored By: Your Name <you@example.com>
  ```
- **PR workflow:** Create a feature branch for changes (never push directly to protected `main`/`master` unless explicitly told). `git fetch` first. Open a PR via `gh pr create` with summary + test plan; do not merge unless asked.
- **Merge default:** `gh pr merge --merge` unless the repo's `AGENTS.md` specifies squash-merge.
- **GitHub comment/PR attribution:** Every comment, issue, or PR body posted by an agent MUST end with this exact blockquote footer (naming the actual harness, never impersonating the owner):
  ```markdown
  ---

  > This reply was sent via an AI coding agent on behalf of @your-github-username - not written by the account owner directly.
  ```
- **Pre-push & Docs freshness gate:** Before every push, verify: Build + Full Tests (zero silent skips) + Lint/Typecheck + Startup smoke test + `docsync check` (when docs/env/routes changed) + README/CHANGELOG/OpenAPI/CLI help freshness. Any failure is a hard STOP unless the user explicitly overrides.

## Post-Build Workflow (after user approval)
1. `desloppify` (`github.com/Dvorinka/desloppify`) - structure, maintainability, performance, architecture clarity.
2. `security-reviewer` / `security-audit` - SAST, vulnerability scan, audit report.
3. `web-design-guidelines` - a11y, UX, anti-patterns (`jury` when scored design review is wanted).
4. Append README scorecard: Performance, Security, Maintainability, Developer Experience.
