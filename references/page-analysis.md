# Full-Depth Page/Feature Analysis

When the user asks to analyze "the whole thing" — a page, feature area, or
component family "every page, every little detail, every element, legal, ui/ux,
features and all the stuff around it" — produce a structured full-surface
analysis **before touching code**. The deliverable is a written report the user
can react to; do not implement until they give direction.

> Inspiration: this method was proven on the Invico "Fakturace" component
> (Go+Gin API, React+Vite web, ~5 300 lines of screen code, goose 146 schema).
> The report below mirrors what landed well there — keep the same sections and
> the same honesty about gaps.

## Output shape

Write the report in chat, in this order:

1. **Runtime state** — what's actually running right now: ports, processes,
   DB name + migration version, row counts, which instance/profile is active,
   preview browser URL and login state. Verify with tools, never guess.
2. **Surface inventory table** — every route that renders the feature:
   `| Route | Screen file | Size | Role |`, plus embedded surfaces and the
   supporting/shared machinery (libs, components) as a second block.
3. **Domain model & lifecycle** — enums (kinds, statuses), the state machine,
   and every conversion path between entity types. Name the file that is the
   single source of truth for each mapping.
4. **Backend / domain-rules inventory** — numbering, integrity/sealing,
   validation gates, legal/compliance items (cite § where applicable), export
   formats, money handling, delivery channels, automation/workers, security
   checks on the write path.
5. **Frontend UX detail** — per surface: filters, batch ops, keyboard nav,
   drag&drop, modals, drafts, error/empty/loading states, i18n key namespaces,
   accessibility notes.
6. **Data model** — tables with the columns that matter (parenthesized, not
   full DDL), JSONB bags, join tables, indexes that live outside migrations.
7. **Honest gaps** — numbered list. Missing ledgers, derived-vs-persisted
   state, indexes outside migrations, silent fallbacks, uncommitted WIP on
   the files you're about to touch, anything unmapped. This section is the
   actual value — do not soften it.

## Method

1. **Confirm runtime first.** `docker ps`, listening ports, health endpoints,
   `/api/meta` or equivalent. Distinguish *your* project's dev servers from
   strangers on the same ports before assuming anything is down.
2. **Enumerate routes** from the router/`main.tsx`, then every file the
   screens import under the feature's namespace — screens, modals, shared
   libs, components, API client, i18n keys.
3. **Read the big files yourself.** Structure-grep first
   (`export function|const X =|data-`), then full-read the cores. Record line
   counts — they communicate surface size honestly.
4. **Fan out read-only exploration for breadth** — see Subagents below.
5. **Cross-check the data model** against migrations and the live DB
   (`information_schema`, goose version). Flag indexes/constraints that exist
   only in production, not in migrations.
6. **Verify one safe read-only flow end-to-end** in the running app or API
   before writing the report — a read-only curl of the list/detail endpoint
   beats ten guesses. Never run mutating flows against live/shared state
   during a read-only analysis; use disposable/staging fixtures or explicit
   user approval for mutating flows, otherwise record them as not run /
   residual risk.

## Subagents — ask first

In the reference session, two read-only explore subagents ran in parallel while
the lead mapped the frontend: one for the **backend inventory** (routes,
handlers, automation workers, compliance) and one for the **data model**
(migrations, live schema, settings keys). That split works well: backend and
schema read in parallel with your own frontend reading, no file overlap.

**Limitation — mandatory:** never spawn subagents (or any new agents, threads,
or delegates) for an analysis without asking the user first. One concise
question naming what each agent will read and why. If declined or the user
doesn't answer, do the whole map inline yourself — it takes longer, it is not
a blocker.

## Honesty rules

- Report what the code does, not what the feature claims. "Detectable, not
  prevented" is the kind of sentence this report exists for.
- File paths and line counts verbatim; `file.ts (1234)` not "a large file".
- Untracked/uncommitted work on the target files is itself a finding — name
  whose WIP it is before any edit.
- If a section is thinner than the others, say so and list exactly which
  files remain unmapped. A partial map with stated edges beats a confident
  bluff.
