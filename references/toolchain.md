# Toolchain - quality gates

The machinery that enforces the rules in `references/architecture.md` and `references/ui-standards.md`.
A rule without a machine checking it is a wish. This locked toolchain is mandatory for TDvorak greenfield/scaffolded repos. In existing repos, established conventions win: use the current equivalent gates and add only the smallest missing check. Never perform a lint, formatter, CI, or security-control-plane migration merely because this skill prefers another tool; migration requires explicit user approval.

## JS/TS lint - Oxlint

- Linter for greenfield/scaffolded repos: **oxlint** (Rust, ESLint-compatible rule names, ~50-100x faster). Never introduce ESLint or Biome into those repos. In an existing ESLint/Biome repo, use the established linter; do not migrate without approval.
- On RAM-constrained machines, pass `--threads=1` to avoid worker memory spikes.
- Config committed per package. `oxlint.config.ts` when `jsPlugins` need object form (local vendored plugins); `.oxlintrc.json` is fine otherwise.
- **anti-slop** (vendored `dmmulroy/anti-slop` -> `tools/oxlint/anti-slop/`): adopted in `references/architecture.md` for greenfield React/TS frontends. Pin `@oxlint/plugins` to the exact `oxlint` version. Record upstream URL, commit SHA, license, and date in `tools/oxlint/anti-slop/UPSTREAM` and review the diff before updating.
- **@shadcn/lint**: agent-first design-system linter for **React + Tailwind v4** projects using `shadcn/ui` (aligned with the repo's configured shadcn primitive base). Add via `jsPlugins: ["@shadcn/lint"]` (`oxlint >= 1.80`). Start new rules at `warn`, ratchet to `error` after cleanup.
- SolidJS projects: `typescript` + `unicorn` + `oxc` plugins only (no `react` rules).
- Type-aware linting: enable `--type-aware` where supported (`tsgo`).

## Formatting

- **oxfmt** (`format` / `format:check` scripts) for greenfield/scaffolded repos. Never introduce Prettier into those repos. In an existing Prettier repo, use the established formatter; do not migrate without approval.
- Go: `gofmt -l` must output nothing - gate it.

## Go

- CI minimum: `go build`, `go test`, `go vet`, `gofmt -l`.
- **`golangci-lint`** in TDvorak greenfield/scaffolded Go CI jobs (and when adding Go CI to an existing repo that lacks it). Pin the action by commit SHA and the linter to an exact version updated through Renovate; in golangci-lint v2 use config `version: "2"` with `linters: { default: standard }` in `.golangci.yml` unless the repo documents otherwise. `go vet` alone misses errcheck, staticcheck QF/SA rules, and dead code. Fix findings before gating; never `--issues-exit-code=0`.
- **`govulncheck`** in TDvorak greenfield/scaffolded Go CI jobs (and when adding Go CI to an existing repo that lacks it). Pin to the newest exact semver tag compatible with the repo's Go toolchain (for example `go run golang.org/x/vuln/cmd/govulncheck@v1.10.0 ./...` on Go >=1.26) and update it deliberately through Renovate; never use a floating latest tag in reproducible CI.
- **Dev loop: `air`** - committed `apps/<api>/.air.toml`; `cd apps/api && air` rebuilds+restarts on save.
- **Profiling: stdlib pprof** - opt-in mount behind `PPROF=1` -> `/debug/pprof/*`. Never enabled by default in public production.

## Task runner - just

- **`justfile`** at repo root (not Makefile): `just --list` is self-documenting; `just verify` / `just check` encodes build+test+lint. Skip if the repo already has a working Makefile.
- Anything run more than once belongs in a recipe, especially env-gated suites (`DATABASE_URL_TEST`, `GOTMPDIR`).

## Shell env - direnv

- **`direnv`** - committed `.envrc` per repo loads gated env automatically per checkout. Inspect `.envrc` before `direnv allow`; it is executable configuration. Committed `.envrc` must be secret-free: reference variable names, token-file paths, or commands that load secrets; never write secret values there. Add `!.envrc` to `.gitignore` next to `!.env.example`.

## API collections - Bruno

- **`bru`** - `.bru` files committed under `bruno/` (`bru run --env prod` works headless in CI) for smoke-checking live/health endpoints. Complement to generated OpenAPI clients, not a replacement.

## Executable correctness evidence

Static gates prove syntax, types, and known bad patterns - not behavior. Apply `references/verification-contract.md` when behavior matters.

- `just verify` or `just check` should include the strongest cheap gates: build, tests, lint/typecheck, generated-code consistency, and startup smoke where the project has a runnable service.
- Regression tests are preferred over ad-hoc probes. The check should have been observed failing before the fix when the harness allows it.
- Go high-value logic: table tests first, standard fuzzing for parsers, `-race` for concurrency, `go-dbtest` for PostgreSQL behavior.
- TS high-value logic: use the repo's existing runner; add property-test dependencies only for high-value invariants.
- SQL correctness: migration apply/rollback or forward-fix evidence plus negative constraint/permission tests.
- Verification ledgers are opt-in for invariant-heavy repos, not a global requirement. If present, ledger commands are executable trust boundaries and must be inspected before use.

## Security scanning & dependency updates

Run the layered open-source pipeline on active TDvorak projects where proportionate (fail CI at HIGH and above). In existing repos, integrate with the current security controls first; do not replace control planes or add every scanner merely because it is listed here.
- **HEXU** (`https://hexu.tdvorak.dev`) - preferred dependency-intelligence control plane when already configured and authorized. Active covered repos should carry a `hexu-scan` workflow on push/PR plus a schedule, use the commit-pinned `Dvorinka/hexu` action, upload with a project-scoped `HEXU_TOKEN` stored in CI secrets, and keep the local/CI gate clean (`hexu ci scan . --fail-on high`; resolve findings or deliberately OpenVEX risk-accept them). OpenVEX risk acceptance requires owner, reason, scope, and expiry/revisit date.
- **gitleaks** - secret detection in pre-push diff + one-time full-history audit on new repos.
- **govulncheck** (Go) / **OSV-Scanner** or `npm audit` / `pnpm audit` (JS, multi-ecosystem) - dependency CVEs.
- **Semgrep** (SAST) - run on repos handling untrusted uploads, parsers, auth, or multi-tenant APIs.
- **trivy fs + image** (`--scanners vuln,secret --severity HIGH,CRITICAL`) - lockfile, OS package, IaC, and container image vulnerabilities. Add Syft+Grype only when SBOM parity is needed.
- **OWASP ZAP baseline** - run a digest-pinned image (`docker run ghcr.io/zaproxy/zaproxy@sha256:<digest> zap-baseline.py -t <url>`) for passive baseline checks; avoid floating `:latest` or `:stable` tags. Active scans only against authorized local or staging targets.
- **Renovate** (self-hosted scheduled workflow, PAT over `GITHUB_TOKEN` so dep PRs trigger CI) - standard across TDvorak repos for grouped updates, Dependency Dashboard, OSV alerts, and `minimumReleaseAge: "7 days"` supply-chain age-gating. Use a least-privilege PAT scoped to required repositories with expiration and rotation. Prefer Renovate over Dependabot when configuring new TDvorak repos; do not migrate an existing repo without approval.

### Found-secret response runbook

When gitleaks/audit surfaces a real credential, treat it as live until proven dead. Never print, log, or commit the secret value at any step.

1. **Inventory, no values:** record variable/file names, commit SHAs, and affected services only. Find suspect commits with `git log --oneline -S'<variable-name>'` - search the variable NAME, never the value; never run `git log -p`/`git show` on suspect ranges because diffs print the secret. Confirm scope with `gitleaks git --redact`.
2. **Verify liveness:** probe the provider's authenticated endpoint with the leaked value supplied via environment variable or a mode-600 secret file, never argv or chat (e.g. Stripe `GET /v1/account` with the key as bearer read from env). `gh auth status`/`aws sts get-caller-identity` test your own session unless the leaked value is explicitly supplied, so do not treat them as proof about the leaked credential. A dead value changes the urgency, not the cleanup.
3. **Rotate at the provider - explicit user approval first:** rotation and revocation are external mutations; get approval before touching provider state. Create the replacement first (Stripe secret keys rotate only in the Dashboard - API cannot do it; GitHub/cloud tokens via their consoles or CLIs), update every consumer (env files `chmod 600`, CI secrets, authorized deploy hosts and configured KERN runner env), restart consumers, then revoke the old value.
4. **Prove rotation:** re-run the provider check with the old value via env (must fail) and the new one (must pass); re-run `gitleaks git --redact` on the affected range.
5. **Baseline last:** only after rotation, add a dated `.gitleaksignore`/allowlist entry with owner + reason + expiry. History rewrite is a last resort and never substitutes for rotation of live credentials.
6. **Record:** note the rotation in the repo's handoff/incident notes for the secret involved (names and dates only, never values).

## Observability

- When configured/authorized for TDvorak repos, use self-hosted **Rustrak** (errors/logs) + **Maple** (OTLP/HTTP traces/metrics) + **Rybbit** (analytics) + **Beszel** (uptime). See `references/observability.md`.

## Hooks - lefthook

- **`lefthook`** at repo root (`lefthook.yml`) is the preferred hook runner for TDvorak greenfield/scaffolded repos; `lefthook install` once per clone. Existing repos keep their hook runner unless migration is approved.
- `pre-push` runs the repo's applicable gates, normally JS lint when configured, `gofmt -l` plus `go vet && go test` when Go exists, and `gitleaks git --log-opts="origin/<default>..HEAD"`. It is a fast local gate, not a substitute for the tier/surface verification contract.
- Note for worktrees: `lefthook` pre-push hooks invoking `node_modules` tools (oxlint plugins) fail in fresh worktrees unless deps are installed (`pnpm install` / `npm ci`), or pushed from an initialized checkout.

## CI gates

- CI must run the linter, typechecker, and tests before build where those surfaces exist.
- Pin third-party GitHub Actions by commit SHA in new TDvorak workflows, or use a digest-pinned/update-managed equivalent. Mutable `main`/`master`/floating major tags are not acceptable for security-sensitive workflows.
- New lint rules land at `warn` on existing code, `error` on greenfield - ratchet `warn` -> `error` after cleanup, never bulk-ignore.

## Local CI verification - act, actionlint, shellcheck

- **act** - run GitHub Actions workflows locally (`act -j <job>`) when editing `.github/workflows/*`.
- **actionlint** - static lint for workflow YAML (includes shellcheck on `run:` blocks).
- **shellcheck** - lint every `.sh` and hook script before push.

## Self-hosted CI - KERN (conditional workstation overlay)

- **KERN** (`https://github.com/Dvorinka/kern`, prod `kern.tdvorak.dev`) is the preferred GitHub Actions-compatible CI fleet when already configured and authorized. It is not a prerequisite for ordinary code work: use the repo-native CI first, then local executable gates, then report or ask when a missing capability is essential. `.github/workflows/` YAML runs unmodified; GitHub App webhooks trigger runs and post check runs/commit statuses back to PRs.
- When using KERN, old GitHub-side self-hosted runner agents are retired: GitHub UI/API "queued" runs on `self-hosted` are zombies - never wait on them. Truth is `kern runs list` / `kern runs show` / `kern runs logs -f` (or the KERN MCP server).
- **Note on `ciwatch`**: current `ciwatch` supports `--backend github|kern`; use `ciwatch preflight` locally where `.ciwatch.yml` exists and `--backend kern` on KERN-managed repos when configured. If an older install lacks the KERN backend, use `kern` CLI/MCP directly.
- **`kern exec <workflow> --dir .`** - preferred offload path on RAM-limited workstations when KERN is already configured and authorized, for Gradle/Android builds, Rust release builds, Docker builds, and large test matrices. Otherwise use the repo-native CI/task runner or bounded local gates. Use root `.kernignore` to keep build outputs/caches out of uploads. Invoke `kern-offload` for workflow templates.
- When KERN is in use and standing authorization or explicit user approval exists for filing external issues, **report KERN bugs/gaps** on `github.com/Dvorinka/kern` with run ID, job/step name, and failing log excerpt (no secrets); otherwise report the finding to the user first. Known limitations: `vars.*` context empty, no `sudo` in job images (bake deps into images), docker unavailable on untrusted fork-PR tiers by design.

## HTTP debugging - mitmproxy

- `mitmproxy` interactive / `mitmdump` headless - capture, inspect, and replay HTTP(S) traffic for webhooks, third-party APIs, and mobile clients.

## Tests - the pyramid, in order of priority

1. **Unit** - `go test` for Go logic where Go exists; `vitest` for frontend pure logic (formatters, parsers, stores) where a frontend test harness exists.
2. **Integration** - `testcontainers-go` or ephemeral Docker Postgres (`-tags=dbtest` per `references/go-dbtest.md`) where database behavior is affected.
3. **E2E** - **Playwright** committed smoke specs are the project baseline for core user flows when a web app and E2E harness exist or the affected flow is critical. Do not block a small change merely because the repo lacks E2E infrastructure; use the strongest executable local evidence and report the missing baseline as residual risk or follow-up. Ad-hoc manual checks do not replace committed specs once the harness exists.
   - **Mobile e2e: Maestro** - committed YAML flows under `apps/<app>/.maestro/` where mobile is in scope.
   - **Desktop e2e** - `tauri-driver` + WebdriverIO (Tauri) or Playwright (Electron) for shell features only.
4. **Load** - **k6** (`grafana/k6`) with SLO thresholds for pre-launch and perf-sensitive endpoints.
- Billing fixtures: use `stripe fixtures` (Stripe CLI) rather than hand-rolled webhook payloads.

## Periodic hygiene

- **`knip`** - dead-export / unused-dependency sweep before cleanup PRs (manual, not a CI gate).
- **`desloppify`** - post-build structural debt scan (`Dvorinka/desloppify`).

## Explicitly skipped

- ESLint (oxlint covers it), Biome (overlaps oxc), Prettier (oxfmt), husky/lint-staged (lefthook).
- Dependabot (retired in favor of self-hosted Renovate with 7d `minimumReleaseAge`).
- Dagger (too heavy for the current KERN-based push/deploy workflow where KERN is used).
- devcontainers (unnecessary abstraction for solo/local setups unless external contributors join).
- Vite+ (`viteplus.dev`) - do not migrate working repos onto RC toolchains.
