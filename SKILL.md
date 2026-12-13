---
name: tdvorak-fullstack
description: Default operating profile for TDvorak projects. Production quality, calm premium UI, predictable architecture, terminal-driven delivery. Applies execution discipline and risk-tiered verification before implementation.
---

## Activation
Default operating profile for TDvorak greenfield or scaffolded work. Inspect the repo first (`AGENTS.md`, `CLAUDE.md`, `justfile`); reuse existing repo conventions unless asked to migrate.

## Memory (`agent-memory-repo`) - mandatory read, gated write
Persistent memory lives in `~/agent-memory` (private remote `github.com/Dvorinka/agent-memory`, branch `main`). At session start invoke `agent-memory-repo` + `jarvis`, then use the cheap read path when the repo exists:
1. When the worktree is clean and remote sync is available, run `git -C ~/agent-memory pull --ff-only` (read-only/review sessions may read local `MEMORY.md` directly unless latest cross-machine state is needed), then read `MEMORY.md` (<4 KB index). If the repo is dirty or unavailable, read what is safe locally and do not block the user's task. Do not repair memory infrastructure unless memory maintenance is the task or the repair is trivially safe.
2. Follow `[[links]]` or grep topic files (`projects/`, `environment/`, `services/`, `work/`, `preferences.md`) for task-relevant context. Treat memory facts as hints; revalidate volatile commands, infrastructure, and repo state before relying on them.
3. Write only when a durable fact worth reusing emerged (preference, architecture decision, infra fact, gotcha) or the user asked for memory. Update relevant **topic files in place** with `[source: ...; added: YYYY-MM-DD]`. **Never append chronological session logs to `MEMORY.md`**, never duplicate, never commit secrets/tokens/passwords. Pure question/review/read-only sessions normally write nothing.
4. If no durable change exists, do not write, commit, or push. If writing, the memory worktree must be clean first; never clean, reset, or overwrite the user's memory changes - report the dirty state and ask when a write is needed. Stage changed files explicitly (never `git add -A`), commit with `Authored By: TDvorak <info@tdvorak.dev>`, and `git -C ~/agent-memory push` because the private remote is configured for standing sync.

## Workflow
Read the minimum references required for the current task before acting; do not preload every reference on every task. `references/execution-discipline.md` always applies to implementation work. `references/verification-contract.md` applies to T1+ work (any executable logic or behavior change); T0 static/copy/no-behavior edits use the lightweight evidence rules in execution discipline.

1. `references/execution-discipline.md` - harness-independent operating loop, authority/trust order, debugging, evidence, review, safety, and reporting discipline.
2. `references/verification-contract.md` - risk-tiered verification, regression-first evidence, negative cases, property/fuzz/mutation guidance, artifact matrix, optional ledger.
3. `references/architecture.md` - backend/API/DB/frontend architecture, React 19, Go patterns, Oxlint anti-slop.
4. `references/ui-standards.md` - calm UI bar, responsive light/dark modes, visual verification.
5. `references/toolchain.md` - Oxlint, Oxfmt, golangci-lint, govulncheck, just, direnv, lefthook, conditional KERN CI overlay, Renovate, security pipeline.
6. `references/observability.md` - Rustrak (errors/logs) vs Maple (OTLP/HTTP traces), Rybbit, Beszel.
7. `references/maps.md` - MapCN first for React geospatial UI; MapLibre GL/Leaflet for SolidJS.
8. `references/terminal-data.md` - rg/fd/jq/yq/TOON/sqlglot discipline.
9. `references/agent-ops.md` & `references/t3code.md` - orchestration, <=2 concurrent subagents, worktrees, and conditional private-machine lanes.
10. `references/ship-verify.md` - Ployz/Dokploy/Cloudflare deploys, verify served artifacts, process-leak sweep.
11. `references/go-dbtest.md` - `-tags=dbtest`, per-lane DBs, pgx & goose gotchas.
12. `references/release-train.md`, `references/upstream-port-sweep.md`, `references/handoff.md`, `references/page-analysis.md` - read before releases, fork syncs, multi-session closeouts, or full-page analyses.
13. Invoke `ponytail` (default `full`) on every coding task - shortest working diff, stdlib first, zero speculative abstractions. Mark deliberate shortcuts with `// ponytail: <limit>, <upgrade path>` (upstream `ponytail` skill alias: `shortcut: <limit>, <when to upgrade>`).

When modifying this skill itself, if `tests/` is present run `python3 tests/test_skill_contract.py` and `python3 tests/mutation_check.py` from the skill root before reporting done. These tests protect structural invariants and prove selected mutations are detected; they do not prove prompt quality.

## Stack (locked for TDvorak greenfield/scaffolds - do not change without user approval)

These defaults are mandatory for TDvorak greenfield or scaffolded work. Existing repositories keep their established conventions unless the user approves migration. Private machine/service rows are conditional preferences when available and authorized, never prerequisites for completing ordinary code work.

<!-- STACK-TABLE-START -->
| Layer | Default | Skill |
|---|---|---|
| Frontend | **React 19 + Vite + TS strict + Tailwind v4 + shadcn/ui** (`pnpm` primary / `npm`) | `react-expert`, `vercel-react-best-practices` |
| Frontend (alt) | **SolidJS + Vite** - only when user explicitly asks; never mix with React | `solidjs-expert` |
| Backend | **Go + Gin**, `zap`/`slog` logging, small packages, CGO-free | `golang-pro`, `go-expert` |
| DB | **PostgreSQL + goose** (versioned migrations) + **sqlc** (or handwritten `pgx/v5`) | `postgres-pro`, `neon-postgres`, `sql-pro` |
| Cache | **DragonflyDB** primary; Redis only if Dragonfly lacks a needed module | `database-optimizer` |
| Auth | **Better Auth** (cookie sessions; TS auth edge with Go session verification, or Go-native cookie sessions for single-binary Go apps); Neon Auth only if opted out of local | `secure-code-guardian`, `security-reviewer` |
| Billing | `stripe-kv-sync` + `t3dotgg/stripe-recommendations` (Stripe authoritative, KV normalized cache; TS billing edge sole KV writer in split mode, or Go-native equivalent; never ad-hoc) | `stripe-kv-sync` |
| API contract | **OpenAPI** single source of truth -> generated TS client + types | `api-designer` |
| Infra / Edge | **Docker Compose** + **Ployz / Dokploy / Traefik** where already used or authorized; **Cloudflare** via beta `cf` CLI (Cloudflare's CLI, not Cloud Foundry) when configured | `devops-engineer` |
| Desktop / Mobile | **Wails** (default) or **Tauri v2**; **React Native + Expo** | `wails`, `tauri-v2`, `react-native-expert` |
| E2E | **Playwright** (web/Electron), **Maestro** (mobile), **tauri-driver** (Tauri) | `playwright-expert` |
| Task / Env / Git | **just** (`justfile`), **direnv** (`.envrc`), **worktrunk** (`wt`) when present, harness-native worktree tools, **Bruno** (`bruno/`) | `cli-developer` |
| CI (local + remote) | **act** + **actionlint** + **shellcheck**; **KERN** (`kern` CLI + MCP) is the preferred CI overlay when already configured (`kern exec` for heavy builds); otherwise use repo-native CI | `kern-offload`, `kern-ops` |
| Dep & Security | **HEXU** (`hexu.tdvorak.dev`) when already configured/authorized + **Renovate** (self-hosted, 7d `minimumReleaseAge`); **gitleaks** + **govulncheck**/**OSV** + **Semgrep** + **trivy** + **ZAP** where proportionate | `security-reviewer`, `security-audit` |
| Observability | **Rustrak** (errors), **Maple** (OTLP/HTTP traces), **Rybbit** (analytics), **Beszel** (uptime) | - |
| Quality / TUI / UI | **oxlint** (anti-slop) + **oxfmt** + **golangci-lint** + **desloppify**; **BubbleTea**; **Boneyard**; **Probo** (on demand) | `desloppify`, `web-design-guidelines` |
<!-- STACK-TABLE-END -->

## Environment-specific overlays

The private install may add `references/workstation-overlay.md` with environment-specific operational detail for private machines and services. Read it only when those services are already available, authorized, and relevant. Never install, provision, or repair private control planes merely to satisfy this skill; use repo-native CI/task runner first, then local executable gates, then report or ask when the missing capability is essential.

## Token Efficiency & Component Order
- `ponytail` (`full`) is always active. `caveman` / `caveman-commit` / `caveman-review` are **on-demand only** (never force caveman by default).
- Component order: 1. Existing project components -> 2. shadcn/ui (or shadcn-solid) -> 3. MapCN for React geospatial UI (MapLibre GL/Leaflet for SolidJS; `references/maps.md`) -> 4. Magic UI MCP only for an explicit visual need -> 5. Custom component (justify in PR).

## Hard Rules
- **Execution discipline:** `references/execution-discipline.md` is mandatory for implementation work. `references/verification-contract.md` is mandatory for T1+ work (any executable logic or behavior change); T0 static/copy/no-behavior edits are exempt from the detailed contract. T1 uses a lightweight internal goal/invariant/verification command unless delegated, uncertain, or touching data/auth/money/security/concurrency; T2 uses the compact explicit contract; T3 uses the full contract plus rollback, affected negative/security/concurrency evidence, and fresh review when available. Final reports separate measured facts from inference and guesses.
- **Autonomous completion & anti-stall:** Complete the full scoped vertical slice and verify it without pausing mid-task to ask whether to continue. On long autonomous loops, checkpoint before context exhaustion using the canonical handoff precedence in `references/handoff.md`; `.cache/handoff.md` is same-checkout transient state only, not canonical cross-agent handoff. One loop keeps one canonical orchestrator thread - continue via send/handoff/transfer, never a per-slice successor thread; stop after 2 consecutive failed/no-verdict runs (circuit breaker in `references/agent-ops.md`).
- **Read-only analysis guard:** When asked only to review, audit, analyze, or compare ("do not fix" / `page-analysis`), make zero edits until approved.
- **Workstation RAM & concurrency cap:** Default to inline execution. Cap concurrent subagents and delegated/thread execution lanes at **<= 2** unless explicitly authorized; never run multiple heavy builds/emulators/browsers concurrently; set `GOTMPDIR=$PWD/.cache/go-tmp` when `/tmp` is tight; pass `--threads=1` to `oxlint`; offload Android/Gradle/Rust/Docker/large test matrices to `kern exec` only when KERN is already configured/authorized; otherwise use repo-native CI or bounded local gates and report the constraint. Never invoke GLM subagents.
- **Multi-agent & worktree safety:** Never run `git reset --hard`, `git checkout -- .`, or `git clean -fd` on shared root checkouts with sibling work; use the harness's worktree isolation, `wt`, or T3 worktree threads when those tools are already available for concurrent edit lanes.
- **Visual verification guard:** When visuals, layout, responsiveness, or interaction changed, verify with headless Playwright (or T3 `preview_*` when browser work is requested and those tools are available) at the relevant breakpoints and themes - normally desktop (~1440px) and phone (~390px), plus light/dark only for surfaces that support both. Zero horizontal overflow. Copy-only changes may use narrower evidence. Never hijack the user's visible desktop via `cua-driver` for standard web checks. If no browser/preview capability exists, record visual verification as not run/residual risk and use the strongest available artifact without claiming visual verification. Prefer existing accessible selectors; add `data-testid` only when no stable selector exists.
- **Relay & external surfaces:** When Relay MCP is configured, inspect `relay.tdvorak.dev` links and attachments through it rather than web fetch; otherwise say Relay access is unavailable. Keep the Nothing Phone 3 audio muted during automated device tests unless audio testing is requested.
- **No fakes & structured debugging:** Never present nonfunctional work as functional: no fake results, stubs, or dead buttons. Incremental delivery may omit a feature, use an honestly labeled disabled state, or hide it behind a feature flag when the user asked for a partial slice. On failures, reproduce -> isolate root cause -> minimal shared fix -> regression test. On "works on X, fails on Y", run `envdiff scan` + `envdiff diff` when `envdiff` is installed; otherwise compare environment, versions, network, and logs with repo-native tooling.
- **Code & formatting:** No emojis in code/UI unless requested. Strict TS with `// SAFETY:` on assertions (`references/architecture.md`). Never duplicate OpenAPI types manually. Use `jq`/`yq`/PyYAML/sqlglot on structured files/SQL, never regex splices. Prefer standard hyphens (`-`) over em dashes in generated project prose/docs.
- **Environment & proof:** Never commit secrets (`.env` gitignored; local secrets in `~/.config/tdvorak/*.token` or `~/.config/tdvorak/*.env` chmod 600). Committed `.envrc` is secret-free; it may reference variable names, token-file paths, or secret-loading commands, never secret values. Task runner first (`just --list`, `package.json`). Gated env wiring lives in `.envrc` or `justfile`. Skipped tests (`t.Skip`, unset env) never count as passed evidence: a skip when its required environment/capability is available counts as FAIL; a skip on changed behavior whose required environment/capability is genuinely unavailable must be reported explicitly as not run/residual risk (blocking T2/T3 sign-off unless an equivalent executable substitute covers the behavior or the user accepts the risk). Before rebasing generated repos, check `git ls-files -v | grep '^S'`. Before seeding dev DBs, check what resets them.

## Git, PRs & Attribution (mandatory)
- **Commit attribution line:** Every commit MUST include `Authored By: TDvorak <info@tdvorak.dev>` above any co-author trailers.
- **PR workflow:** Work on a feature branch (never push directly to protected `main`/`master` unless explicitly instructed). `git fetch` first. When a PR is requested or part of the requested delivery workflow, open it via `gh pr create` with summary + test plan; do not push or open external PRs/issues/comments unasked, and do not merge unless asked.
- **Merge default:** `gh pr merge --merge` (normal merge commit) unless the repo's `AGENTS.md` / conventions specify squash-merge (e.g. `Relay`).
- **GitHub comment/PR attribution:** Every comment, issue, or PR body posted by an agent MUST end with an honest disclaimer naming the active harness (never falsely claim Devin.ai when running Claude/Codex/Antigravity):
  ```markdown
  ---

  > Sent via an AI coding agent (<harness>) on behalf of @Dvorinka - not written by the account owner directly.
  ```
- **Pre-push & Docs freshness gate:** Before every push, run the repo's applicable existing gates: build when buildable, tests covering the changed surface, lint/typecheck when configured, and startup smoke when an affected runnable app/service surface exists. Do not skip an existing gate that covers the change; absence of a harness is residual risk or follow-up, not a reason to bootstrap unrelated infrastructure. Zero silent skips means inspect executed-suite output: skipped tests never count as passed evidence; treat a skip as FAIL when its required environment/capability is available, and report genuinely unavailable-environment skips explicitly as not run/residual risk (blocking T2/T3 sign-off without an equivalent executable substitute or user acceptance). Run `docsync check` when installed; run README/CHANGELOG/OpenAPI/CLI freshness checks only when docs, env, routes, contracts, or CLI interfaces changed. Any failure is a hard STOP unless the user explicitly overrides.

## Issue Tracking & Post-Build
- **Private issues -> Linear:** Workspace `tdvorak`, team `TDV` via `linear` CLI (check `command -v linear` first; if `~/.local/bin/linear` symlink target is missing, note it cleanly). Public issues -> GitHub.
- **Post-build audit:** Run the full `desloppify` -> `security-reviewer` / `security-audit` -> `web-design-guidelines` -> README scorecard audit only for releases, large features, security-sensitive changes, periodic hygiene windows, or explicit user request. Otherwise report it as not run/out of scope for the tier.
- **MyBox / ELXTECH (`MyBox*` or `github.com/ELXTECH/`):** Mandatory `mybox-way` skill.
