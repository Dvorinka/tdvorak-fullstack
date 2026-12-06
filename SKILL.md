---
name: tdvorak-fullstack
description:
  Default operating profile for TDvorak projects. Production quality, calm premium UI, predictable architecture, terminal-driven delivery. Read references before acting.
---

## Activation
Default operating profile for TDvorak greenfield or scaffolded work. Inspect the repo first (`AGENTS.md`, `CLAUDE.md`, `justfile`); reuse existing repo conventions unless asked to migrate.

## Memory (`agent-memory-repo`) - mandatory every session
Persistent memory lives in `~/agent-memory` (private remote `github.com/Dvorinka/agent-memory`, branch `main`). At session start invoke `agent-memory-repo` + `jarvis`, then run the loop:
1. `git -C ~/agent-memory pull --ff-only` and read `MEMORY.md` (<4 KB index).
2. Follow `[[links]]` or grep topic files (`projects/`, `environment/`, `services/`, `work/`, `preferences.md`).
3. Update relevant **topic files in place** for durable facts only (preferences, architecture decisions, infra, gotchas) with `[source: ...; added: YYYY-MM-DD]`. **Never append chronological session logs to `MEMORY.md`**, never duplicate, never commit secrets/tokens/passwords.
4. Stage changed files explicitly (never `git add -A`), commit with `Authored By: TDvorak <info@tdvorak.dev>`, and `git -C ~/agent-memory push`.

## Workflow (read references before acting)
1. `references/architecture.md` - backend/API/DB/frontend architecture, React 19, Go patterns, Oxlint anti-slop.
2. `references/ui-standards.md` - calm UI bar, responsive light/dark modes, visual verification.
3. `references/toolchain.md` - Oxlint, Oxfmt, golangci-lint, govulncheck, just, direnv, lefthook, KERN CI, HEXU, security pipeline.
4. `references/observability.md` - Rustrak (errors/logs) vs Maple (OTLP/HTTP traces), Rybbit, Beszel.
5. `references/maps.md` - MapCN first for geospatial UI.
6. `references/terminal-data.md` - rg/fd/jq/yq/TOON/sqlglot discipline.
7. `references/agent-ops.md` & `references/t3code.md` - T3 Code orchestration, <=2 concurrent subagents, worktrees, HP-WIN11.
8. `references/ship-verify.md` - Ployz/Dokploy/Cloudflare deploys, verify served artifacts, process-leak sweep.
9. `references/go-dbtest.md` - `-tags=dbtest`, per-lane DBs, pgx & goose gotchas.
10. `references/release-train.md`, `references/upstream-port-sweep.md`, `references/handoff.md`, `references/page-analysis.md` (read before releases, fork syncs, multi-session closeouts, or full-page analyses).
12. Invoke `ponytail` (default `full`) on every coding task - shortest working diff, stdlib first, zero speculative abstractions. Mark deliberate shortcuts `// ponytail: <limit>, <upgrade path>`.

## Stack (locked - do not change without user approval)

| Layer | Default | Skill |
|---|---|---|
| Frontend | **React 19 + Vite + TS strict + Tailwind v4 + shadcn/ui** (`pnpm` primary / `npm`) | `react-expert`, `vercel-react-best-practices` |
| Frontend (alt) | **SolidJS + Vite** - only when user explicitly asks; never mix with React | `solidjs-expert` |
| Backend | **Go + Gin**, `zap`/`slog` logging, small packages, CGO-free | `golang-pro`, `go-expert` |
| DB | **PostgreSQL + goose** (versioned migrations) + **sqlc** (or handwritten `pgx/v5`) | `postgres-pro`, `neon-postgres`, `sql-pro` |
| Cache | **DragonflyDB** primary; Redis only if Dragonfly lacks a needed module | `database-optimizer` |
| Auth | **Better Auth** (cookie sessions); Neon Auth only if opted out of local | `secure-code-guardian`, `security-reviewer` |
| Billing | `stripe-kv-sync` + `t3dotgg/stripe-recommendations` (never ad-hoc) | `stripe-kv-sync` |
| API contract | **OpenAPI** single source of truth -> generated TS client + types | `api-designer` |
| Infra / Edge | **Docker Compose** + **Ployz / Dokploy / Traefik**; **Cloudflare** via `cf` CLI | `devops-engineer` |
| Desktop / Mobile | **Wails** (default) or **Tauri v2**; **React Native + Expo** | `wails`, `tauri-v2`, `react-native-expert` |
| E2E | **Playwright** (web/Electron), **Maestro** (mobile), **tauri-driver** (Tauri) | `playwright-expert` |
| Browser (live) | **browser-harness** (`~/Developer/browser-harness`) - real logged-in Chrome via CDP | - |
| Hardware / Boxes | **Nothing Phone 3** (local USB/ADB, keep muted); **HP-WIN11** (Windows/GUI/fallback emulator) | `hp-win11` |
| Task / Env / Git | **just** (`justfile`), **direnv** (`.envrc`), **worktrunk** (`wt`), **t3code** (`t3`), **Bruno** (`bruno/`) | `cli-developer` |
| CI (local + remote) | **act** + **actionlint** + **shellcheck**; **KERN** (`kern` CLI + MCP) is the **sole CI** (`kern exec` for heavy builds) | `kern-offload`, `kern-ops` |
| Dep & Security | **HEXU** (`https://hexu.tdvorak.dev`, `.github/workflows/hexu-scan.yml`); **gitleaks** + **govulncheck**/**OSV** + **Semgrep** + **trivy** + **ZAP** | `security-reviewer`, `security-audit` |
| Observability | **Rustrak** (errors), **Maple** (OTLP/HTTP traces), **Rybbit** (analytics), **Beszel** (uptime) | - |
| Quality / TUI / UI | **oxlint** (anti-slop) + **oxfmt** + **golangci-lint** + **desloppify**; **BubbleTea**; **Boneyard**; **Probo** (on demand) | `desloppify`, `web-design-guidelines` |

## Authored Agent CLIs (prefer over ad-hoc scripts; all emit `--json`)
- **docsync** (`github.com/Dvorinka/docsync`) - docs drift vs code (`check --format sarif`, `--baseline`).
- **envdiff** (`github.com/Dvorinka/envdiff`) - snapshot/diff DNS, TLS, ports, HTTP, hashed env keys across machines.
- **ciwatch** (`github.com/Dvorinka/ciwatch`) - `ciwatch preflight` locally; waits/pushes/checks GitHub Actions or self-hosted KERN CI (`backend: kern`).
- **repolint** (`github.com/Dvorinka/repolint`) - 16 local repo hygiene rules + `--remote` GitHub check before publishing.
- **agentsync** (`github.com/Dvorinka/agentsync`) - `agentsync doctor`, `agentsync repo [--fix]`, `agentsync threads` for harness configs, skills, memory, local bins, and T3 thread hygiene.
- **agenttrace** - session cost/token/duration telemetry (`--overview -f json --baseline`).

## Token Efficiency & Component Order
- `ponytail` (`full`) is always active. `caveman` / `caveman-commit` / `caveman-review` are **on-demand only** (never force caveman by default).
- Component order: 1. Magic UI MCP (if wired) -> 2. shadcn/ui (or shadcn-solid) -> 3. MapCN (`references/maps.md`) -> 4. Existing project components -> 5. Custom component (justify in PR).

## Hard Rules
- **Autonomous completion & anti-stall:** Complete the full scoped vertical slice and verify it without pausing mid-task to ask whether to continue. On long autonomous loops, checkpoint state in `.cache/handoff.md` or `docs/development/execution-state.json` before context exhaustion.
- **Read-only analysis guard:** When asked only to review, audit, analyze, or compare ("do not fix" / `page-analysis`), make zero edits until approved.
- **Workstation RAM & concurrency cap:** Default to inline execution. Cap concurrent subagents at **<= 2**; never run multiple heavy builds/emulators/browsers concurrently; set `GOTMPDIR=$PWD/.cache/go-tmp` when `/tmp` is tight; pass `--threads=1` to `oxlint`; offload Android/Gradle/Rust/Docker/large test matrices to `kern exec`. Never invoke GLM subagents.
- **Multi-agent & worktree safety:** Never run `git reset --hard`, `git checkout -- .`, or `git clean -fd` on shared root checkouts with sibling work; use `isolation: "worktree"` or `wt` / `t3 thread start --worktree` for concurrent edit lanes.
- **Visual verification guard:** For web UI changes, screenshot with headless Playwright (or T3 `preview_*` when browser work is requested) at desktop (~1440px) and phone (~390px) in **both light and dark modes**; zero horizontal overflow. Never hijack the user's visible desktop via `cua-driver` for standard web checks. Add `data-testid` to automated UI elements.
- **Relay & external surfaces:** Inspect `relay.tdvorak.dev` links and attachments via Relay MCP (not web fetch). Keep Nothing Phone 3 audio muted during automated device tests unless audio testing is requested.
- **No fakes & structured debugging:** Zero fake results, stubs, or dead buttons. On failures, reproduce -> isolate root cause -> minimal shared fix -> regression test. On "works on X, fails on Y", run `envdiff scan` + `envdiff diff`.
- **Code & formatting:** No emojis in code/UI unless requested. Strict TS with `// SAFETY:` on assertions (`references/architecture.md`). Never duplicate OpenAPI types manually. Use `jq`/`yq`/PyYAML/sqlglot on structured files/SQL, never regex splices. Prefer standard hyphens (`-`) over em dashes in prose and docs.
- **Environment & proof:** Never commit secrets (`.env` gitignored; tokens in `~/.config/tdvorak/*.token` chmod 600). Task runner first (`just --list`, `package.json`). Gated env vars live in `.envrc` or `justfile`. Silently skipped tests (`t.Skip`, unset env) count as FAIL. Before rebasing generated repos, check `git ls-files -v | grep '^S'`. Before seeding dev DBs, check what resets them.

## Git, PRs & Attribution (mandatory)
- **Commit trailer:** Every commit MUST include `Authored By: TDvorak <info@tdvorak.dev>` above any co-author trailers.
- **PR workflow:** Work on a feature branch (never push directly to protected `main`/`master` unless explicitly instructed). `git fetch` first. Open PRs via `gh pr create` with summary + test plan; do not merge unless asked.
- **Merge default:** `gh pr merge --merge` (normal merge commit) unless the repo's `AGENTS.md` / conventions specify squash-merge (e.g. `Relay`).
- **GitHub comment/PR attribution:** Every comment, issue, or PR body posted by an agent MUST end with an honest disclaimer naming the active harness (never falsely claim Devin.ai when running Claude/Codex/Antigravity):
  ```markdown
  ---

  > Sent via an AI coding agent (<harness>) on behalf of @Dvorinka - not written by the account owner directly.
  ```
- **Pre-push & Docs freshness gate:** Before every push, verify: Build + Full Tests (zero silent skips) + Lint/Typecheck + Startup smoke test + `docsync check` (when docs/env/routes changed) + README/CHANGELOG/OpenAPI/CLI help freshness. Any failure is a hard STOP unless the user explicitly overrides.

## Issue Tracking & Post-Build
- **Private issues -> Linear:** Workspace `tdvorak`, team `TDV` via `linear` CLI (check `command -v linear` first; if `~/.local/bin/linear` symlink target is missing, note it cleanly). Public issues -> GitHub.
- **Post-build audit:** `desloppify` -> `security-reviewer` / `security-audit` -> `web-design-guidelines` -> README scorecard.
- **MyBox / ELXTECH (`MyBox*` or `github.com/ELXTECH/`):** Mandatory `mybox-way` skill.
