# Handoff

Session-close and continuation convention. Read before reporting "done" on multi-session work, pausing a long autonomous run, handing work to another agent, or approaching context exhaustion.

## Canonical state artifact

One active lane has exactly one canonical current-state artifact. Precedence:

1. The repo's existing handoff/state convention, when one exists.
2. A branch-visible Markdown handoff for multi-session or multi-agent work: default to `HANDOFF.md` at repo root for ongoing repo/queue continuation; use `docs/<area>/handoff-<date>.md` when closing out a bounded feature/lane alongside an existing `docs/<area>/` directory.
3. `docs/development/execution-state.json` only when the repo already uses structured execution state or the task requires machine-readable state.
4. `.cache/handoff.md` only for same-checkout transient context-pressure checkpoints. It is never the canonical artifact for another worktree, machine, PR, or agent unless explicitly copied into one.

If several artifacts exist, the canonical one must say so and the others must point to it. Do not maintain divergent duplicate state. A handoff another agent or machine must use must be committed/pushed through the existing lane flow or explicitly transferred; do not assume an uncommitted local file is visible elsewhere.

Other artifacts:

- **Client mail draft** - `MAIL-<proj>-<date>.md` when a human stakeholder awaits questions, deliverables, or confirmation. Draft, never send.
- **Memory closeout** - durable one-line bullets in `~/agent-memory`. Memory is the index, not the long-form project state.

## Resumption-complete template

A cold agent must be able to continue without reading chat history:

```text
Owner:
Updated at:
Canonical artifact:
Goal:
Approved scope:
Completed:
Current state:
Next action:
Measured evidence:
Inferred or unverified claims:
Open risks:
Exact verification commands:
Branch / worktree / PR:
Environment / deploy / migration state:
Files or lanes owned by other agents:
Blocked on user:
```

When `execution-state.json` is used, it must carry the same information in snake_case keys: `owner`, `updated_at`, `canonical_artifact`, `goal`, `approved_scope`, `completed`, `current_state`, `next_action`, `measured_evidence`, `inferred_or_unverified_claims`, `open_risks`, `verification_commands`, `branch`, `worktree`, `pr`, `environment_state`, `deploy_state`, `migration_state`, `other_agent_lanes`, and `blocked_on_user`. Do not invent a smaller machine-readable format that loses resumption state. Field types: `owner`, `updated_at` (ISO-8601 UTC, e.g. `YYYY-MM-DDTHH:MM:SSZ` with optional fractional seconds), `canonical_artifact`, `goal`, `current_state`, `next_action`, `branch` (`"none"` if non-git), `environment_state`, `deploy_state`, and `migration_state` are non-empty strings; `approved_scope`, `completed`, `measured_evidence`, `inferred_or_unverified_claims`, `open_risks`, `verification_commands`, and `other_agent_lanes` are string arrays; `worktree` is a nullable string (`null` or `"none"` when no worktree is active); `blocked_on_user` is a nullable string (`null` when unblocked); `pr` is a nullable string or int (`null`, string, or int).

Content rules:

- Completed work includes commits, PR numbers, deployed SHAs, artifact hashes when relevant, and DB goose version.
- Pending work is ordered. Each item carries the smallest pointer that resumes it: issue id, file, failing test, or exact command.
- Measured evidence names commands and outcomes. Do not record "tested" without the command or artifact.
- Record gotchas that cost time and would cost the next agent time again.
- Record which deploys are live, which migrations were applied manually, and which env vars exist where. Never record secret values.
- State decisions only the user can make under `Blocked on user`.

## Rules

- For long-running, multi-session, delegated, high-risk, or interruption-prone mutable/implementation sessions, write the handoff before the final summary to the user and link the file; ordinary single-session edits do not need a handoff file, and strict read-only analysis sessions use an in-chat checkpoint or request approval before creating or editing a handoff file.
- Test for resumption: could a cold agent continue this in three weeks without re-reading chat history? If not, add the missing state.
- Open items stay open in text. Mark `[added]`, `[pending]`, or `[blocked]` rather than deleting lines that are still true.
- Do not use handoff text as a substitute for verification. A claim without evidence stays in `Inferred or unverified claims`.
- Do not paste raw session logs into memory or handoff files. Distill durable facts and exact resumption state.
- `git fetch` before claiming a bug or task is still real; another agent may already have landed the fix.
