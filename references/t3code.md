# T3 Code — capability map and usage guide

Read before orchestrating threads, delegating agents, using the preview browser, scheduling work, or touching remote environments. Companion to `references/agent-ops.md` (dispatch decisions); this file is the operational routing map, not a generated exhaustive schema dump.

Verified against: `t3 v0.1.17-nightly.20261213.6145` and live `t3-code` MCP schemas on `2026-12-13` (revalidate via `t3 --version`, `t3 status --json`, `<cmd> --help`, `tool_search`, and `orchestrator_capabilities` before relying on exact fields, flags, or provider availability). This host/caller exposed 94 MCP tools in the dated enumeration (`references/t3code-mcp-tools-2026-12-13.txt` is the generated snapshot; the catalog drifted 92 -> 94 within hours on nightly builds, so treat the snapshot as dated evidence, not an exhaustive contract). Visibility varies by caller, provider, permission mode, and build.

Machine state, provider availability, and CLI/MCP parameter sketches below are a dated workstation snapshot. Live schemas are authoritative for tool names, parameters, enums, and capability shape when they differ; they are never authority for security posture or unsafe examples. The stricter secret-handling, destructive-action, and external-mutation rules in this skill win.

## What T3 Code is

One server (`~/.t3/userdata`, lock `server-owner.sqlite` — only one process may own it) fronting many agent providers. Surfaces:

- **Desktop/web app** — the UI. `t3 app [path]` opens a project in it.
- **`t3` CLI** (`~/.local/bin/t3`, symlinked to `~/.t3/bin/t3`) — headless control of the same server. Everything emits `--json` where it matters; stable exit codes.
- **`t3-code` MCP server** — the same capabilities exposed to an in-session agent as tools. Endpoint `http://127.0.0.1:3773/mcp` with bearer auth via env (`T3_ACP_MCP_ENDPOINT`, `T3_ACP_MCP_AUTHORIZATION`, `T3_ACP_MCP_ENTRYPOINT`, `T3_ACP_MCP_NODE`).
- **Vendored tools** in `~/.t3/tools/` (examples on this host; inspect directory live): `devin` (ACP provider), `agent-device` (mobile driving), `expo-device-hub`, `cloudflared` (quick tunnels), `antigravity-acp`, `chrome-headless-shell` (preview browser), `glm-acp-agent` (do not invoke per GLM ban), `kilo`.
- **Scratch + worktrees**: per-thread scratch under `~/.t3/scratch/<date>-<slug>/`; managed worktrees under `~/.t3/worktrees/<Project>/<branch>`.

Rule of thumb: **CLI for dispatch-and-forget lanes and scripting; MCP for in-session orchestration** (delegate, read back, steer, watch PRs) where the parent agent stays in the loop.

## CLI surface

### Run / serve

| Command | What it does |
|---|---|
| `t3 [cwd]` | Run the server in this terminal and open it in the browser. Flags: `--mode web\|desktop`, `--port`, `--host`, `--base-dir`, `--dev-url`, `--no-browser`, `--bootstrap-fd`, `--auto-bootstrap-project-from-cwd`, `--log-ws-events`, `--tailscale-serve`, `--tailscale-serve-port`, `--lan`. |
| `t3 serve [cwd]` | Run the server in this terminal without opening a browser, and print pairing details. Accepts the same server flags as `t3` except `--auto-bootstrap-project-from-cwd`. |
| `t3 app [path]` | Open a project in the running desktop app. |
| `t3 status [--json]` | Service install state + remote access settings (Connect, LAN). |
| `t3 up` | One-shot remote access + background service setup. `--connect` (T3 Connect via account), `--lan`, `--headless`, `--yes`. `t3 connect` is the same as `up --connect`. |
| `t3 service install|restart|uninstall|status|protect` | systemd user service. `protect` shields the server from agents under memory pressure (needs sudo). |

Snapshot machine state (revalidate via `t3 status --json`): service is typically not installed when the desktop app owns `~/.t3/userdata`; Connect/LAN settings live in `~/.t3/service.env`.

### Auth / pairing / remote clients

- `t3 pair [--scope ...] [--ttl 5m] [--tailscale]` — mint a pairing token, prints QR (default TTL 5m; extend only when the pairing flow demonstrably requires it). **Default grants a broad read/write/operate scope set** — always pass `--scope` explicitly for least privilege (check `t3 pair --help` for exact choices; includes `orchestration:read|operate`, `settings:write`, `providers:manage`, `environment:maintain`, `preview:operate`, `diagnostics:read`, `terminal:read|operate`, `source-control:write`, `filesystem:read|write`, `relay:read|write|configure`, `access:read|write`).
- `t3 auth pairing create|list|revoke` and `t3 auth session issue|list|revoke` — one-time pairing tokens and scoped bearer sessions for headless/remote clients. When issuing a token (`--token-only` / `--json`), always set least-privilege `--scope` + short TTL, pre-create a mode-600 file (`mktemp`, `umask 077`, or `install -m 600 /dev/null <file>`), and redirect stdout directly into it (or pipe straight into a secret manager) — never let bearer tokens enter agent output, chat, logs, shell history, or committed files (otherwise use `request_secret` or a manual user flow).
- `t3 environment link <url> --pairing-code <code> [--access read-only|approval-required|auto-accept-edits|auto|full-access]` — link another machine's T3 server; `list`, `unlink` to manage. Agents here can then run threads there.

### Projects

- `t3 project add <path> [--title]` — register a repo. Register each repo individually; parent dirs are not projects.
- `t3 project remove|rename`, plus MCP `t3_project_list|create|read|update|delete|clone` for scripts/default model/icons/pinned/archived.
- Project `scripts` (set via `t3_project_create/update`) run on worktree create / settle — the T3 equivalent of worktrunk hooks (`npm install`, env copy, `runOnWorktreeCreate`, `previewUrl` + `autoOpenPreview`).

### Threads (the workhorse)

```
t3 thread start <project|path> <msg> [--title] [--provider P --model M]
    [--worktree <ref>] [--branch <name>] [--wait] [--json]
t3 thread list [--project <id|path>] [--json]
t3 thread show <id> [--messages N] [--json]
t3 thread send <id> <msg|-> [--wait] [--json]
```

- `--worktree` accepts a branch, tag, or commit; `--branch` names the new branch. Worktree lands in `~/.t3/worktrees/<Project>/<branch>`.
- `--wait` blocks for the reply; **exit 1 = run failed, exit 2 = waiting on an answer** (a question/approval card is up — answer it in the app or via MCP `t3_pending_request`).
- `send` to a busy thread queues the message as its next turn; nothing is interrupted. `-` reads the message from stdin.
- No `--worktree` on `send`/`show` — only `start` creates worktrees.

### Ops / diagnostics

| Command | Purpose |
|---|---|
| `t3 doctor [--fix] [--dry-run]` | Inspect/repair the data dir; restarts the service as needed. |
| `t3 trace summary` | Summarize the server trace file: counts, rates, latency. |
| `t3 triage [--agent claude\|codex\|antigravity]` | Have claude/codex/antigravity investigate a T3 problem and draft an issue. |
| `t3 policy show\|check\|templates` | Inspect/validate the admin managed policy; emit Win/macOS templates. |
| `t3 theme set\|show\|clear` | Environment-wide theme defaults pushed to clients. |
| `t3 browser setup` | Prepare a Linux host for the headless preview browser (Chrome sandbox, libs, fonts). |
| `t3 update [version] [--channel stable\|nightly\|preview]` / `t3 uninstall` | Self-update / remove (projects and threads kept). |

## MCP surface (`t3-code`)

### Preview browser — `preview_*` + `t3_preview_list` / `t3_preview_close`

In-app browser pane automation for THIS thread's tabs. Tab lifecycle uses `t3_preview_list` and `t3_preview_close`; page automation uses `preview_*`. `t3_preview_list` shows tabs; only `runtime:'server'` tabs are automatable — desktop-app tabs are the user's, say so and stop.

- Lifecycle: `preview_open` (`url` or `target:{kind:'environment-port',port,path?}` for dev servers; `open=false` for background; `reuseExistingTab=false` + returned `tabId` when running parallel subagents), `preview_navigate`, `t3_preview_close`, `preview_status`, `preview_dialog` (accept/dismiss prompts).
- Perception: `preview_snapshot` (accessibility tree + elements + screenshot size; refs die on navigation, a new snapshot, or handoff - re-snapshot), `preview_evaluate` (JS, ≤64 KB result), `preview_wait_for` (locator/selector/text/urlIncludes conditions).
- Action: `preview_act` — `click|type|hover|select|drag|upload|press|scroll`; target via `locator='aria-ref=<ref>'` from the snapshot, `x`+`y` for coordinates, `paths` for file uploads, `key`+`modifiers` for keys.
- Emulation/verification: `preview_resize` (`fill|freeform|preset` — presets are device form factors only: `iphone-*`, `pixel-7`, `ipad-*`, `samsung-galaxy-*`, `surface-*`, `galaxy-z-fold-5`, `asus-zenbook-fold`, `nest-hub*`; desktop sizing uses `freeform` with `width`/`height` or `fill`; verify live enum with `tool_search`), `preview_set_appearance` (dark/light/system), `preview_recording_start|stop` (returns local file path, ≤50 MiB).
- `html_preview` (render check → PNG + console output) and `html_render` (show a finished HTML page inline in the reply; use theme CSS vars `--background`, `--chart-1..6`, etc.; fluid widths, fixed pixel chart heights, no `vh`/`height:100%`).

### Delegation — child agents

- `orchestrator_capabilities` — providers, models, options, runtime modes. **Call first**; `search` finds models beyond the short list.
- `delegate_task` — one child agent, `task` only (no parent history). Key params: `target:{providerInstanceId, driverKind, model, options:{optionId: string|boolean}, environmentId, projectId}` (object map overriding inherited options; `{}` clears; note `orchestrator_capabilities` reports `inheritedOptions` as `[{id,value}]` output), `isolation:'shared'|'worktree'`, `mode:'async'|'wait'` (default `'async'`), top-level `timeoutMs` (for `mode:'wait'` only, `<= 45000 ms` — a timeout does NOT cancel the child), `role` (implementation/research/review/design/test/general), `runtimeMode`/`interactionMode`.
- `task_status` (workState: working / waiting_for_children / result_available — a finished turn with live children is NOT done; reading the summary marks it delivered), `task_cancel`.
- `create_threads` — batch up to 20 top-level threads in this checkout (not delegation; inherits project/branch/worktree; only for explicitly user-requested persistent lanes and still subject to the workstation <= 2 concurrent lane cap unless explicitly authorized).
- `t3_thread_launch` — one top-level thread bound to a workspace: `workspaceStrategy` `root|existing_worktree|worktree` (with `baseRef`, `startFromOrigin`, `branch`, `worktreePath`), `scratch:true` for no-project, `modelSelection`, `runtimeMode`, `interactionMode`, `message` ≤120k chars, up to 8 attachments, `clientRequestId` for safe retries (only for explicitly user-requested persistent lanes; still subject to the workstation <= 2 concurrent lane cap unless explicitly authorized).

Provider and model availability changes across T3 updates and host configs: always query `orchestrator_capabilities` (and its `search` parameter for catalog models) live before choosing `providerInstanceId`, `model`, or `target.options` rather than relying on a cached static list.

**Loops and successor threads:** One autonomous roadmap/chain loop = one canonical orchestrator thread. Continue it via `t3_thread_send`, `t3_thread_handoff`, or `t3_thread_transfer` — never mint a new top-level thread per slice. Progress lives in the repo's canonical artifact (`ROADMAP.md` checkboxes, handoff state), not thread titles. Circuit breaker per `references/agent-ops.md`: stop after 2 consecutive failed/no-verdict runs, roadmap completion, or the user-set budget. Do not delegate mechanical steps (restack, verdict comments, CI reruns, single-file edits, test runs) — keep them inline per the agent-ops delegation threshold.

**Turn-end async discipline:** before ending a turn with outstanding async work (delegates, watches, scheduled tasks, background commands), state the next concrete action and the resume mechanism in the reply; when a canonical state artifact applies, record both there too (read-only or ordinary single-session work states it in chat only - never create files for it). Passive waits ("Background task completed.") are not progress — either act on the result or explicitly hand off.

### Thread control plane — `t3_thread_*` + friends

- Read: `t3_thread_list` (filter statuses/titleContains/settled/snoozed, `allProjects`, paging), `t3_thread_read` (`view:messages|activity`, newest-first; paginate older with `beforePosition`=`earlierPosition`, or forward from start with `afterPosition=-1` then `nextPosition`, cut-off text via `itemId`+`textOffset`), `t3_thread_search` (title/branch/PR/project then message text; skips subagents).
- Write: `t3_thread_send` (`mode:auto|queue|steer|restart` — steer = mid-turn update, restart = interrupt+restart; sending to a finished child thread starts a fresh task and returns its `taskId`), `t3_thread_update` (rename/regenerate title), `t3_thread_interrupt`, `t3_thread_wait` (`untilDelegatedWorkSettled` for whole subtrees), `t3_thread_configure` (switch provider/model/options mid-thread; permission modes stay).
- Context: `t3_thread_transfer` — `fork` (copy from `sourcePoint` latest_stable|run|checkpoint into a new thread), `merge_back`, `status`.
- Cross-machine move: `t3_thread_handoff` moves THIS thread with its code/edits toward another environment and can handle linking; distinct from `t3_worktree_handoff` (moves this thread into a worktree). Stop at a safe point and use it only when handoff is intended.
- Turn/user output: `t3_submit_output` returns structured data when the caller supplied a schema; `send_to_user` shows Markdown mid-turn only when the user must read it before the turn ends.
- Lifecycle: `t3_thread_organize` — pin/unpin, snooze(+`snoozedUntil`)/unsnooze, settle/unsettle, archive/unarchive, mark_unread.
- Queue + questions: `t3_queue` (list/read/edit/cancel/reorder/promote_to_steer on queued messages), `t3_pending_request` (list/read/respond to user questions — cannot approve permission requests).
- Worktrees: `t3_worktree_status`, `t3_worktree_list` (refs + checkout paths), `t3_worktree_handoff` (fails if this thread already has a worktree — check `t3_worktree_status` first; moves THIS thread into a new worktree+branch; runs setup script; ends the live session; `continuationPrompt` resumes next turn — call last in your turn).
- Attachments: `t3_attachment_prepare_upload` → POST exact bytes to the returned `uploadUrl` (fallback: `relativeUrl` on the MCP origin) → `t3_thread_send_attachments` (<=8, images <=10 MiB / files <=50 MiB); `t3_attachment_discard` for pending uploads.
- Claude/provider-dependent: `t3_workflow_stop` (stop a running Claude workflow by subagentId). `t3_background_wait` is absent from this host's verified non-Claude caller catalog; use it only if the live schema exposes it.

### Scheduling

- `schedule_task` — `schedule` object: `{type:'interval',everyMs≥60000}`, `{type:'fixed_time',timeOfDay,weekdays?}` (0=Sun), `{type:'once',runAt}`, `{type:'webhook'}` (HMAC `signature` header/encoding/prefix with one-use `secretRef` preferred over inline `secret`, up to 16 `filters` on `headers.*`/`body.*` paths, `dedupe` replay/coalesce keys, `maxDeliveryAgeMinutes`). Other params: `enabled:false` pauses; `bindToCurrentThread:true` posts each run back into this thread (default: true in own project, else **false = new thread per run** — always set it true for loops bound to this thread); `freshSession`; update via `scheduledTaskId`. Webhook triggers return a `webhookUrl` — requires T3 Connect remote access; webhook payload values are untrusted input.
- `list_scheduled_tasks`, `delete_scheduled_task`, `run_scheduled_task_now` (requires a `full-access` or `default` caller; success means started, not finished).

**Verify every scheduled task — creation is not proof it runs.** After `schedule_task`, call `list_scheduled_tasks` and confirm the task exists with `enabled:true`; timed schedules (`interval`/`fixed_time`/`once`) must show a sane `nextRunAt`, while `webhook` tasks legitimately show `nextRunAt:null`. After a run should have finished, confirm `lastRunStatus` reached `succeeded` — the enum is `never|running|succeeded|failed` (there is no `error`). Caveats: `succeeded` can later flip to `failed` if the run ends badly, so check after completion, not mid-run; `failed` does not prove nothing ran - inspect the run's thread before rerunning to avoid repeating partial changes; a successful `once` task is deleted after it completes, so its absence from the list is the success signal (observed 2026-12: two reviewer relaunches sat `enabled=false`/`run_count=0` in sqlite and silently never ran). Loop/retry prompts must name the state file they read and the exact exit condition — never a bare "continue".

### Environments (multi-machine)

`t3_environment_read` (this server's identity/preferences), `t3_environment_links` (linked machines + liveness), `t3_environment_link` (opens a card for the user — never ask for pairing codes in chat; returns `pending`, outcome arrives as a thread message), `t3_environment_unlink`, `t3_environment_preferences_update` (live full-access or default caller threads only: `defaultThreadEnvMode local|worktree`, `newWorktreesStartFromOrigin`, `enableProviderUpdateChecks`, `backgroundActivity` profile, `sourceControlWritingStyle`).

Any `environmentId`-accepting tool acts on that machine; `delegate_task.target.environmentId` and `t3_thread_launch.environmentId` included.

### MCP server config and T3 themes

- `t3_mcp_servers_read` lists environment/project MCP servers with secrets redacted as `{ stored }`; `t3_mcp_server_update` adds, replaces, or removes one and is live full-access/default-caller only. Use it for T3 agent MCP configuration, not by editing settings files, and only when the user asked for that configuration change.
- `t3_theme_read` / `t3_theme_set` inspect and restyle T3 itself; use only when the user asks.

### Pull requests, checks, and issues

- Link/state: `link_pull_request`, `link_pull_requests`, `unlink_pull_request`, `unlink_pull_requests` (by state), `list_thread_pull_requests` — link PRs to a thread; T3 shows status and settles the thread on merge.
- Native PR actions: `pull_request_create` (pushes this thread's branch or supplied `head`, then opens/links the PR), `pull_request_list`, `pull_request_read`, `pull_request_update`, `pull_request_respond`, `pull_request_review`, `pull_request_merge` (expected-head guarded). Use these when available; pushes, reviews, comments, merges, and other external mutations still require explicit user request or authorization.
- Checks: `ci_logs` reads failing-check logs; `ci_rerun` reruns failing or named checks only when authorized.
- `watch_pull_request` / `unwatch_pull_request` — wakes the thread on failed checks, passed required checks, new comments/reviews, conflicts. **After calling, end your turn; the watch persists across wakes — do not re-call it.** Old comments are handled first; only later ones wake.
- `write_pull_request_guides` / `read_pull_request_guide` — generate/read a stored review guide (tour) for up to 20 PRs; runs take minutes in a temp checkout.
- Issues: `create_issue`, `read_issue`, `list_issues`, `comment_on_issue`, `set_issue_state`, `link_issue`, `unlink_issue`, `list_thread_issues`. Link issues worked on or filed; create/comment/state mutations only when requested or authorized.

### Devices (mobile)

`device_list` (iOS simulators + Android emulators per host), `device_open` (boots + shows in the Device panel, returns the pinned `agent-device` CLI call), `device_close`, `device_screenshot`. Drive taps/text with the `agent-device` CLI; `expo-device-hub` for Expo workflows.

### Secrets

`request_secret` — private card, waits for the user. `delivery:'secretRef'` (default) returns a one-use ref for T3 tools; `delivery:'file'` writes a restricted file — consume it only through stdin, a file descriptor, a secret-file flag, or an interactive prompt (e.g. `sudo -S -p '' <cmd> < "$file"`), never expand it into command-line argv (`"$(cat <file>)"`). If a tool only accepts a secret via argv, use a user-side manual flow or ask explicitly before accepting that exposure. `value` is only for migrating already-exposed or accidentally pasted material into secret storage when unavoidable — never ask the user to paste secrets into chat text. Never put secrets in `task` prompts or commits.

## Recipes

**Parallel implementation lanes (CLI - only for explicitly user-requested persistent lanes; subject to the workstation <= 2 concurrent lane cap unless explicitly authorized):**
```sh
t3 project add ~/path/to/repo            # once per repo
t3 thread start <project> "<task spec>" --worktree <default-ref> --branch feat/x --wait --json
t3 thread list --project <project> --json   # poll; t3 thread show <id> --messages 20
```

**In-session fan-out (MCP):** `delegate_task` per lane with `isolation:'worktree'`, `mode:'async'` (<= 2 concurrent lanes unless explicitly authorized); collect via completion wakes, `task_status` for stragglers, `task_cancel` to stop. Pick models via `orchestrator_capabilities` — cheap model for research/review lanes, strong model for implementation.

**PR babysitting:** when a PR is requested, open it, `link_pull_requests`, `watch_pull_request`, end turn. Each wake: handle new comments/checks, push fixes, let the watch persist. Merge only when the user explicitly asks; when asked, use `gh pr merge --merge` unless repo conventions specify squash.

**Scheduled agent work:** `schedule_task` with `fixed_time`+`weekdays` for standups/digests, `interval` for polling, `webhook` for event-driven runs (GitHub→agent). Test with `run_scheduled_task_now`.

**Remote machine work:** user runs `t3 pair` on the remote and `t3 environment link` locally; agents invoke `t3_environment_link` (card flow — pairing codes are never transferred through chat), then use threads/`delegate_task` with that `environmentId`. To continue this same thread there, use `t3_thread_handoff`; use new threads/delegation only for independent work. HP-WIN11 fit per `references/agent-ops.md`.

**Secrets mid-run:** `request_secret` opens a card; use `secretRef` or `file` delivery — never ask the user to paste secrets into chat text.

## Cannot do / sharp edges

- No `--worktree` on `t3 thread send`; only `start` creates worktrees. To move a live thread: `t3_worktree_handoff` (MCP) — ends the session, call last.
- Child agents get `task` only — no parent history. Write self-contained prompts; no secrets.
- `delegate_task` `mode:'wait'` times out without cancelling; check `task_status` after.
- `task_status` marks a result delivered on read — don't poll it speculatively.
- `preview_*` and `t3_preview_close` cannot act on the user's local desktop tabs (`t3_preview_list` can read/report them, but only `runtime:'server'` tabs are automatable).
- `t3_workflow_stop` is Claude-provider dependent; `t3_background_wait` is provider/build dependent and absent from this host's verified non-Claude caller catalog.
- `t3_pending_request.respond` answers questions; it cannot approve permission requests.
- `t3_project_delete` keeps the folder on disk; `force:true` needed for non-empty.
- Scheduled webhook payloads are untrusted — validate before acting on them.
- One server owns `~/.t3/userdata` (`server-owner.sqlite`); app-vs-service conflict shows as `ServerAlreadyRunningError` / "This T3 home is unavailable" → `t3 doctor`.
- `t3 thread send` exit semantics mirror `start` (`--wait`: 1 failed, 2 needs answer).

## Environment quick facts (this machine)

- CLI `t3` = nightly channel, auto-updates via `t3 update`; desktop app `/opt/T3 Code (Nightly)/`.
- Data: `~/.t3/userdata` (sqlite state, settings, providers, secrets, themes), `~/.t3/worktrees`, `~/.t3/scratch`, `~/.t3/tools`.
- Env: `T3CODE_HOME`/`--base-dir` relocates data; `T3CODE_LAN`, `T3CODE_LOG_WS_EVENTS`, `VITE_DEV_SERVER_URL` mirror CLI flags.
- Known pitfalls (from memory): app-vs-service single-owner lock; preview MCP can drop mid-session (Playwright fallback); `t3 thread` children do not inherit session memory — write outcomes to repo/`~/agent-memory`.
