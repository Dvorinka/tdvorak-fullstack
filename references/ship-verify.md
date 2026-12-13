# Ship & Verify

Deploy-and-verify runbook for TDvorak projects. Read before any deploy, release verification, or "it's live" claim. The recurring failure mode across projects: **trusting a stamp instead of the artifact**.

## Ground rules

- **Verify the served artifact, not the stamp.** Env stamps, image tags, and deploy UIs can all lie when a build reuses an old layer or snapshot. Verify by checking served JS chunks for the new feature/build hash, binary `--version`, health/meta commit SHAs, or `activeDeployments` in the platform API.
- **Deploy from a clean worktree at the target SHA.** Deploy tools snapshot the working tree; a dirty checkout ships uncommitted work or reverts sibling edits. Create a lane-unique scratch worktree outside `/tmp` (e.g. `dir="$(mktemp -d "${HOME}/.cache/<app>-deploy.XXXXXX")" && git worktree add "$dir" <target-sha>`), record its path in handoff state if interrupted, and remove only worktrees created by the current lane (`git worktree remove "$dir"`).
- **Never stop at "queued" or "building".** Wait for `SUCCESS`, verify migrations landed, and run read-only live smoke checks (health, version/build SHA, served assets, read-only endpoints). Run mutating core flows only on staging, or on production with explicit user approval and isolated test data.
- **Process-leak sweep:** Whenever starting a local dev server/API/Vite process for verification, record PID, process group ID (PGID) or a launcher-written pidfile, command, and cwd, then verify the actual listening PID/command/cwd after startup (detached wrappers like `setsid` and dev servers can fork children). Before reporting done, terminate only ownership-matched agent process groups and use `ss -tlnp` on Linux (or `lsof -iTCP -sTCP:LISTEN -P -n` on macOS/BSD, `netstat -ano` on Windows) as a final cross-check; never terminate pre-existing user or system processes without explicit confirmation.

## Ployz & Netcup / Dokploy / Cloudflare

- **`ployz deploy --project <p>`**: queues a server-side build (~5-8 min). If the local follow command times out, poll `ployz deployment ls` until healthy.
- **`ployz set` stages env changes** - they do NOT reach runtime bundles until a subsequent `ployz deploy` bakes/restarts them.
- **Build context isolation**: Docker builds scoped to an app subdir (`apps/web`) cannot import repo-root `docs/` via `?raw` unless copied or inside context.
- **Staging probes**: verify the served build hash/string directly rather than relying solely on synthetic probe status codes.
- **Image pinning & Dokploy**: pin third-party Docker images by immutable `@sha256:` digest rather than floating tags when stability matters; verify Cloudflare Tunnel ingress and webhook WAF bypass rules after domain changes.
- **Backup safety**: never push backups or restore snapshots without verifying source directories are non-empty (`empty-source guard`) and diffing applied goose migrations against `information_schema` after restores.

## Railway (fallback / legacy projects only)

- Use only for projects still hosted on Railway. Primary workloads migrated to Netcup via Ployz / Dokploy.
- `railway up` must run from the service directory or dedicated deploy script (never repo root when services are nested).
- `railway domain` bare creates a domain; `railway domain list` lists existing ones.
- Read-only DB probe: `railway connect Postgres --tunnel-only -P 15444` -> inspect migrations/schema -> terminate tunnel when finished.
- Stuck `INITIALIZING` builds hold the slot; clear them via the platform API before retrying.

## Local verify stacks

- Vite for agent verification: when detaching across tool calls (`setsid nohup ...`), run in its own process group, record PGID/pidfile, and verify the actual listening child PID/command/cwd for cleanup. Prefer loopback (`127.0.0.1`) plus port-forwarding/proxy; use `--host 0.0.0.0` only when off-loopback browsers truly need access, keep it temporary, and record the exposure.
- Auth-walled APIs behind a clean browser profile: proxy dev traffic cleanly or mint a scoped dev/magic session per the repo's `justfile` / `AGENTS.md` recipe.
- `BrowserRouter` uses path routing (`/route/:id`), not hash routing (`#/`).

## Go build environment

- `/tmp` is a small tmpfs on the workstation (~6.8G) - cgo and Go linkers fail with `disk quota exceeded` on large builds. Export `TMPDIR` and `GOTMPDIR` under `$PWD/.cache/go-tmp` or `$HOME/.cache/gotmp` before heavy `go build`/`go test`/push hooks.

## UI verification gate

- When visuals, layout, responsiveness, or interaction changed, verify with browser evidence at the relevant breakpoints and themes - normally phone (~390px) and desktop (~1440px), plus light/dark only for surfaces that support both. Require zero horizontal overflow (`scrollWidth <= innerWidth`) and no clipped/overlapping controls. Copy-only changes may use narrower evidence.
- Use headless Playwright (`mcp-playwright` or `playwright` CLI) when available, or T3 `preview_*` tools when browser work is requested and those tools are available; never hijack the user's visible desktop window via `cua-driver` for standard web UI checks. If no browser/preview capability exists, record visual verification as not run/residual risk and use the strongest available artifact without claiming visual verification.
