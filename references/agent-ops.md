# Agent Operations - dispatch, worktrees, remote machines

Read before spawning parallel work, dispatching agents, or working on another machine.

## Control surface: T3 Code

- `t3` CLI at `~/.local/bin/t3`, data dir `~/.t3/` (per-thread scratch in `scratch/`, managed worktrees in `worktrees/`).
- T3 Connect is enabled on the workstation; the background service is optional (`t3 up`, `t3 service install`). See `references/t3code.md` for the full CLI and MCP surface.

## Dispatch & concurrency policy

| Need | Route |
|---|---|
| Quick read-only search or small/medium edit | Work inline - no subagent overhead |
| Broad multi-module research or disjoint parallel lanes | At most **2 concurrent subagents** by default (`delegate_task` with `isolation: "worktree"` for writers) |
| Parallel long-running feature lanes in one repo | `t3 thread start <project> <msg> --worktree <ref> --branch <n>` per lane - isolated worktree and branch |
| Long autonomous chain | Checkpoint state in `docs/development/execution-state.json` + `HANDOFF.md` + lockfile (single active thread, never uncapped fan-out) |
| Manual side-branch for yourself | `wt switch -c <branch>` - worktrunk hooks automate install/env-copy |
| Work that must run on another machine | `t3 environment link <url> --pairing-code <code>` (mint the code with `t3 pair` there), then start threads against that environment |

### Guardrails
1. **Default inline:** Do not spawn subagents for tasks finishable in 1-2 turns. Cap concurrent workers at `<= 2` on RAM-limited workstations unless authorized.
2. **Avoid paid/quota-wasting models unless explicitly asked:** Verify provider quota before parallel fan-out rather than launching doomed batches.
3. **Read-only analysis guard:** When asked only to review, audit, or analyze (`page-analysis`), report findings first and make zero repo edits until approved.
4. **Respect sibling checkouts:** Never run `git reset --hard`, `git checkout -- .`, or `git clean -fd` on a shared checkout with concurrent work.

## t3 thread lifecycle

1. `t3 project add <path>` if the repo isn't registered (register each repo individually).
2. `t3 thread start <project> <msg> --worktree main --branch <lane> --wait --json` (`--wait` exits 1 = run failed, 2 = waiting on an answer).
3. Follow-ups: `t3 thread send <id> <msg> --wait`; inspect: `t3 thread show <id> --messages 20`; list: `t3 thread list --project <id|path> --json`.
4. Each thread's worktree lands under `~/.t3/worktrees/` on its own branch - review and merge through the normal PR flow. Never push to `main`.

## Scoped client tokens & Memory boundary

- `t3 pair --scope orchestration:operate --scope terminal:read --ttl 1h` mints pairing tokens for remote clients. Full scope list via `t3 pair --help` - always pass explicit `--scope` for least privilege.
- Child `t3` threads do NOT inherit session memory or context. Put durable outcomes back into the repo (PR, docs, `HANDOFF.md`) or `~/agent-memory` topic files per the memory loop - never leave results trapped only inside a thread.
- `agenttrace` reports session cost/token/duration with `--baseline` delta gating - use when auditing orchestration efficiency.
