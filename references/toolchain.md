# Toolchain - quality gates

The machinery that enforces the rules in `architecture.md` and `ui-standards.md`.
A rule without a machine checking it is a wish. Applies to every project.

## JS/TS lint - Oxlint

- Linter: **oxlint** (Rust, ESLint-compatible rule names, ~50-100x faster). Never ESLint, never Biome.
- On RAM-constrained machines, pass `--threads=1` to avoid worker memory spikes.
- Config committed per package. `oxlint.config.ts` when `jsPlugins` need object form (local vendored plugins); `.oxlintrc.json` is fine otherwise.
- **anti-slop** (vendored `dmmulroy/anti-slop` -> `tools/oxlint/anti-slop/`): adopted in `architecture.md` for greenfield React/TS frontends. Pin `@oxlint/plugins` to the exact `oxlint` version.
- **@shadcn/lint**: agent-first design-system linter for **React + Tailwind v4**. Add via `jsPlugins: ["@shadcn/lint"]` (`oxlint >= 1.80`). Start new rules at `warn`, ratchet to `error` after cleanup.
- SolidJS projects: `typescript` + `unicorn` + `oxc` plugins only (no `react` rules).
- Type-aware linting: enable `--type-aware` where supported (`tsgo`).

## Formatting

- **oxfmt** (`format` / `format:check` scripts). Never Prettier.
- Go: `gofmt -l` must output nothing - gate it.

## Go

- CI minimum: `go build`, `go test`, `go vet`, `gofmt -l`.
- **`golangci-lint`** in every Go CI job (`golangci/golangci-lint-action`, `version: v2.x`, `default: standard` in `.golangci.yml`). `go vet` alone misses errcheck, staticcheck QF/SA rules, and dead code. Fix findings before gating; never `--issues-exit-code=0`.
- **`govulncheck`** (`go run golang.org/x/vuln/cmd/govulncheck@latest ./...`) in every Go CI job.
- **Dev loop: `air`** - committed `apps/<api>/.air.toml`; `cd apps/api && air` rebuilds+restarts on save.
- **Profiling: stdlib pprof** - opt-in mount behind `PPROF=1` -> `/debug/pprof/*`. Never enabled by default in public production.

## Task runner - just

- **`justfile`** at repo root (not Makefile): `just --list` is self-documenting; `just verify` / `just check` encodes build+test+lint. Skip if the repo already has a working Makefile.
- Anything run more than once belongs in a recipe, especially env-gated suites (`DATABASE_URL_TEST`, `GOTMPDIR`).

## Shell env - direnv

- **`direnv`** - committed `.envrc` per repo loads gated env automatically per checkout (`direnv allow` once). Add `!.envrc` to `.gitignore` next to `!.env.example`.

## API collections - Bruno

- **`bru`** - `.bru` files committed under `bruno/` (`bru run --env prod` works headless in CI) for smoke-checking live/health endpoints. Complement to generated OpenAPI clients, not a replacement.

## Security scanning & dependency updates

Run the layered open-source pipeline on active projects (fail CI on HIGH/CRITICAL):
- **gitleaks** - secret detection in pre-push diff + one-time full-history audit on new repos.
- **govulncheck** (Go) / **OSV-Scanner** or `npm audit` / `pnpm audit` (JS, multi-ecosystem) - dependency CVEs.
- **Semgrep** (SAST) - run on repos handling untrusted uploads, parsers, auth, or multi-tenant APIs.
- **trivy fs + image** (`--scanners vuln,secret --severity HIGH,CRITICAL`) - lockfile, OS package, IaC, and container image vulnerabilities. Add Syft+Grype only when SBOM parity is needed.
- **OWASP ZAP baseline** - `docker run ghcr.io/zaproxy/zaproxy:stable zap-baseline.py -t <url>` (passive header/DAST check; active scans only against staging).
- **Renovate** (self-hosted scheduled workflow, PAT over `GITHUB_TOKEN` so dep PRs trigger CI) - standard across all repos for grouped updates, Dependency Dashboard, OSV alerts, and `minimumReleaseAge: "7 days"` supply-chain age-gating. Prefer Renovate over Dependabot; retire legacy `.github/dependabot.yml` when migrating a repo to Renovate.

## Observability

- Self-hosted **Rustrak** (errors/logs) + **Maple** (OTLP/HTTP traces/metrics) + **Rybbit** (analytics) + **Beszel** (uptime). See `references/observability.md`.

## Hooks - lefthook

- **`lefthook`** at repo root (`lefthook.yml`), `lefthook install` once per clone.
- `pre-push` runs: JS lint, `gofmt -l`, `go vet && go test`, `gitleaks git --log-opts="origin/<default>..HEAD"`.
- Note for worktrees: `lefthook` pre-push hooks invoking `node_modules` tools (oxlint plugins) fail in fresh worktrees unless deps are installed (`pnpm install` / `npm ci`), or pushed from an initialized checkout.

## CI gates

- CI must run the linter, typechecker, and tests before build.
- New lint rules land at `warn` on existing code, `error` on greenfield - ratchet `warn` -> `error` after cleanup, never bulk-ignore.

## Local CI verification - act, actionlint, shellcheck

- **act** - run GitHub Actions workflows locally (`act -j <job>`) when editing `.github/workflows/*`.
- **actionlint** - static lint for workflow YAML (includes shellcheck on `run:` blocks).
- **shellcheck** - lint every `.sh` and hook script before push.

## Self-hosted CI - KERN (the sole CI executor)

- **KERN** (`https://github.com/Dvorinka/kern`) - GitHub Actions-compatible CI fleet. `.github/workflows/` YAML runs unmodified; GitHub App webhooks trigger runs and post check runs/commit statuses back to PRs.
- Old GitHub-side self-hosted runner agents are retired: GitHub UI/API "queued" runs on `self-hosted` are zombies - never wait on them. Truth is `kern runs list` / `kern runs show` / `kern runs logs -f` (or the KERN MCP server).
- **Note on `ciwatch`**: `ciwatch` currently targets GitHub Actions API (`gh api`); use `ciwatch preflight` locally where `.ciwatch.yml` exists, and use `kern` CLI/MCP on KERN-managed repos until KERN backend support lands in `ciwatch`.
- **`kern exec <workflow> --dir .`** - default offload path on RAM-limited workstations for Gradle/Android builds, Rust release builds, Docker builds, and large test matrices. Use root `.kernignore` to keep build outputs/caches out of uploads. Invoke dedicated offload templates for workflow templates.
- **Report KERN bugs/gaps** as issues on `github.com/Dvorinka/kern` with run ID, job/step name, and failing log excerpt (no secrets). Known limitations: `vars.*` context empty, no `sudo` in job images (bake deps into images), docker unavailable on untrusted fork-PR tiers by design.

## HTTP debugging - mitmproxy

- `mitmproxy` interactive / `mitmdump` headless - capture, inspect, and replay HTTP(S) traffic for webhooks, third-party APIs, and mobile clients.

## Tests - the pyramid, in order of priority

1. **Unit** - `go test` for Go logic (required); `vitest` for frontend pure logic (formatters, parsers, stores).
2. **Integration** - `testcontainers-go` or ephemeral Docker Postgres (`-tags=dbtest` per `references/go-dbtest.md`).
3. **E2E** - **Playwright** committed smoke specs covering core user flows in CI (ad-hoc manual checks do not replace committed specs).
   - **Mobile e2e: Maestro** - committed YAML flows under `apps/<app>/.maestro/`.
   - **Desktop e2e** - `tauri-driver` + WebdriverIO (Tauri) or Playwright (Electron) for shell features only.
4. **Load** - **k6** (`grafana/k6`) with SLO thresholds for pre-launch and perf-sensitive endpoints.
- Billing fixtures: use `stripe fixtures` (Stripe CLI) rather than hand-rolled webhook payloads.

## Periodic hygiene

- **`knip`** - dead-export / unused-dependency sweep before cleanup PRs (manual, not a CI gate).
- **`desloppify`** - post-build structural debt scan (`Dvorinka/desloppify`).

## Explicitly skipped

- ESLint (oxlint covers it), Biome (overlaps oxc), Prettier (oxfmt), husky/lint-staged (lefthook).
- Dependabot (retired in favor of self-hosted Renovate with 7d `minimumReleaseAge`).
- Dagger (too heavy for current push -> KERN -> deploy workflow).
- devcontainers (unnecessary abstraction for solo/local setups unless external contributors join).
- Vite+ (`viteplus.dev`) - do not migrate working repos onto RC toolchains.
