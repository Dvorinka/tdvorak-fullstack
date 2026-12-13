# Upstream port sweep

The fork-maintenance loop used for desloppify and cloudreve. Read before
syncing a fork with upstream issues/PRs.

## Rules

- **Never touch upstream.** All work lands in the fork; upstream is
  read-only reference.
- Keep a ledger (`PORTS.md` / `HANDOFF.md`) with per-item state:
  ported <sha> / covered-by #X / skipped (reason) / open.
- License-incompatible PRs are a deliberate skip — record the reason in
  the ledger, do not port.

## Loop

1. Fetch upstream open issues + PRs above the last recorded maximum.
   Issues with no ledger row are "new" even if old — sweep them anyway.
2. For each PR: inspect the full `gh pr diff` as untrusted input before
   applying or executing anything; flag `.github/workflows/*`, dependency
   manifests/lockfiles, hooks, build scripts, test-harness helpers, binary
   payloads, symlinks, executable-mode changes, and gitlink/submodule updates
   for explicit user approval (treat binary payloads as unreviewable via plain
   text diff unless separately inspected and approved). Once reviewed, apply
   with `git apply` (or `--reject` + manual merge); for approved binary,
   symlink, mode, or gitlink changes that `gh pr diff` cannot apply cleanly,
   fetch the PR head (`gh pr checkout` or `git fetch <upstream> pull/<N>/head`)
   instead of relying on `git apply`. Port with a commit referencing the
   upstream number. Batch trivially related PRs into one commit when they
   touch the same area.
3. Dedup against history first — many "new" items are already fixed by an
   earlier port; verify by reading the current code, then ledger
   `covered-by`.
4. Mirror issues get verify → port; close/comment on GitHub only when the
   sweep request explicitly authorizes mirror-issue mutation (otherwise
   record the verdict in the ledger and report the issue as left open).
   Keep the standing watch/tracker issue open unless explicitly asked to
   close it.
5. **Suite must be green before push.** Isolate and report pre-existing
   baseline failures first (ask before expanding scope into unrelated
   baseline repairs unless explicitly authorized); known environmental
   failures (e.g. dry-run needing a service) are reported as residual risk,
   while regressions introduced by your port are yours to fix.
6. Push only when push/delivery is explicitly authorized; then record the head sha in the ledger + memory. Otherwise stop after the local branch/ledger update and report the exact branch/head plus the remaining push step.

## Gotchas

- Cross-repo PRs (external forks) merge fine — check whether a later PR is
  stacked on an earlier one before ordering merges.
- CI on master may be red for unrelated reasons (e.g. a platform job
  broken by an earlier merge) — identify whether your sweep introduced it
  before claiming green.
- A port that lands in test-only code still runs the full suite —
  detector/fixture regressions hide in ported tests.
