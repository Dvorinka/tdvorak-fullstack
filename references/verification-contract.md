# Verification Contract

Concrete evidence contract for implementation work. Read before T1+ executable logic or behavior changes; T0 static/copy/no-behavior edits are exempt. Typical triggers: bug fixes, features, refactors, migrations, user-visible or security-sensitive changes, releases, or work where "it probably works" is unacceptable.

The goal is evidence at appropriate strength, not ceremony.

## 1. Evidence strength

Use sufficient evidence and report it honestly. Sufficiency is judged by:

- **fidelity** - closeness to the artifact and environment users receive
- **coverage** - breadth and depth of behavior exercised
- **reproducibility** - whether another agent can rerun the check
- **independence and safety** - whether evidence is more than the author's claim and can be gathered without unsafe side effects

Evidence types:

- **Runtime artifact evidence** - the deployed or locally running system performs the requested behavior. Strong for fidelity when safe; usually sampled unless broadly exercised.
- **Executable behavior evidence** - regression, integration, end-to-end, migration, property, fuzz, or contract checks pass. Strong for coverage and reproducibility.
- **Static evidence** - typecheck, build, lint, schema validation, generated-code consistency. Fast gate, not behavior proof.
- **Inspection evidence** - diff review, caller trace, reasoning over invariants. Useful but weaker than execution.
- **Claim evidence** - documentation, comments, issue text, memory, model belief. Verify before relying on it.

There is no universal ordering among runtime and executable evidence. Broad bounded or exhaustive executable evidence can outrank a single manual runtime sample. Never probe production or mutable systems merely to satisfy fidelity.

When evidence is limited, label it:

- `exhaustive`: every reachable case in a precisely defined finite model was checked. Rarely valid for real systems.
- `bounded`: checked within explicit depth, time, input, or model limits. Useful, not proof.
- `sampled`: selected or random cases passed. Useful, not comprehensive.
- `inspection`: no executable check; reasoning only.

Do not use "verified" without saying what was verified.

Stopping rule: once the assigned tier minimum, affected trust-boundary negative cases, and relevant artifact checks pass, stop. Report residual risk instead of expanding into unrelated hardening, harness bootstrapping, or speculative verification.

## 2. Risk tiers

Assign the highest tier triggered by any part of the change. Escalate when uncertainty or blast radius is high, even if the diff is small. Objective escalation examples: unknown caller count or schema impact, external-service behavior not yet observed, shared auth/money/concurrency helper, data-loss potential, production exposure, or many affected users/tenants.

| Tier | Examples | Minimum evidence before done |
|---|---|---|
| T0: trivial | copy change, comment, formatting, simple config with no behavior change | exact diff review plus parser, formatter, typecheck, or config validation where applicable |
| T1: local logic | pure helper, isolated component state/logic without layout or cross-screen flow changes, internal refactor, ordinary bug fix | focused regression/unit/table test or equivalent executable probe; lint/typecheck when configured; caller sweep |
| T2: integrated behavior | API endpoint, database migration, cross-component flow, user-visible layout/responsive/multi-component UI, background job, webhook | T1 plus integration/startup smoke, negative and boundary case, and artifact evidence appropriate to the surface |
| T3: high risk | auth, billing, permissions, privacy, destructive operations, concurrency, cryptographic/token handling, money, ledger balances, broad refactor, production release with user or data impact | T2 plus explicit invariants, adversarial/fresh review when available, rollback plan, relevant concurrency/security checks, and property/fuzz/mutation evidence where justified |

Real-world side effects (payments, emails, deletion, production mutation) always require explicit user approval for the specific action and target. Testing must avoid accidental side effects.

### Scaling judgment terms

- `when available` means the capability or reviewer actually exists and its cost fits the task. If absent, say what was missing; do not pretend the check happened.
- `where justified` means the expected cost of a defect outweighs the cost of writing and maintaining the check. High-value logic defaults to yes; glue, copy, generated code, and layout usually default to no.
- `appropriate evidence` means evidence for the user-facing surface actually changed. Do not run irrelevant matrix rows just to look thorough.
- If uncertain, choose one tier higher for irreversible, security, privacy, money, or data-loss risk. Choose a lower tier only when the change is isolated, reversible, and well understood.

## 3. Risk contract fields

Before editing T1+ work, establish the tier-appropriate contract. The full field set is required for T2/T3 and for T1 work that is delegated, uncertain, or touching data/auth/money/security/concurrency:

```text
Goal:
Risk tier:
Must not break:
Riskiest unknown:
Invariant or falsifiable behavior:
Blast radius / data at risk:
Verification command(s):
Rollback or escape path:
```

The invariant must be falsifiable. Bad: "the modal works." Better: "after submit succeeds, exactly one row exists, the modal closes, and duplicate submit is disabled."

If the invariant cannot be written yet, the behavior is not understood well enough for confident implementation.

Ceremony scales by tier: T0 static/copy/no-behavior edits are exempt. T1 needs only a lightweight internal goal, invariant or falsifiable behavior, and verification command unless delegated, uncertain, or touching data/auth/money/security/concurrency. T2 uses the compact explicit contract (all fields above in compact form). T3 uses the full contract plus rollback, affected negative/security/concurrency evidence, and fresh review when available.

## 4. Regression-first loop

For bug fixes:

1. Write or identify the smallest executable check that demonstrates the bug.
2. Run it before the fix and capture the failure.
3. Fix the root cause once.
4. Run the same check and confirm it passes.
5. Add adjacent negative and boundary coverage where the trust boundary warrants it.

If the test harness cannot express the failure, use the strongest substitute: a temporary script, `curl` probe, database assertion, browser trace, or race/fuzz run. Say why the normal harness could not express it. Do not present the substitute as a permanent regression test.

## 5. Negative and boundary cases

Every trust boundary needs at least one deliberate negative check where feasible:

- unauthorized user cannot perform the action
- malformed input is rejected without corrupting state
- duplicate submit or retry does not duplicate money/inventory/state
- migration constraint rejects invalid rows
- expired or wrong token cannot authenticate
- timeout, cancellation, or partial failure does not leave ambiguous state without a defined outcome
- UI empty/loading/error states render intentionally

A positive-path-only test is usually sampled evidence, not proof of correctness.

## 6. Property, fuzz, and mutation evidence

Use stronger techniques selectively where they repay their cost.

Good candidates:

- parsers, serializers, encoders, validators
- money, quantities, inventory, ledger balances
- authorization policy matrices
- ordering, idempotency, retry, and reconciliation logic
- state machines and lifecycle transitions
- concurrency or cancellation behavior

Rules:

- Property-based tests are useful when inputs are broad and invariants are clear.
- Fuzz tests are useful for parser/validator robustness and panic/error discovery.
- Mutation evidence means a deliberately seeded fault was caught by the check. It is stronger than "the test passes," but it is not mandatory for every project or dependency.
- Do not add a property or mutation dependency merely to satisfy dogma. Use one already present, or add one only when the invariant is high-value enough to justify it.
- Mutation tools that blindly edit implementation text are weak evidence unless the seeded faults represent realistic defects.

Language fit:

- Go: table-driven tests first; `go test -race` for concurrency; standard fuzzing for parsers; integration tests through `go-dbtest` for PostgreSQL behavior.
- TypeScript: use the repo's existing Vitest/Jest runner; property tests only where the runner and invariant justify them.
- SQL: migration apply evidence, rollback or forward-fix evidence appropriate to data risk, constraint negative tests, permission tests, and direct schema inspection.
- UI: behavior test plus visual artifact evidence when appearance or responsiveness matters.

## 7. Artifact verification matrix

Verify the surface users actually receive:

| Surface | Required evidence when changed |
|---|---|
| Frontend build | production build succeeds and, when behavior/visuals changed, the built app is served and inspected |
| Visual/responsive UI | screenshots or browser evidence for relevant breakpoints and themes, per `references/ui-standards.md` |
| API | server starts, route responds, generated contract/client stays consistent, failure status and body are correct |
| Database | migrations apply cleanly, schema matches intent, constraints reject invalid data, rollback or forward-fix path is understood |
| Worker/job | job executes once under normal conditions and duplicate/retry semantics are explicit |
| Deploy/release | deployed artifact identifier, health endpoint, smoke workflow, and logs are checked; localhost is insufficient |
| CLI/script | `--help` or equivalent startup succeeds and the primary path runs on a controlled fixture |
| Desktop app | desktop bundle builds and launches cleanly in the target shell (or local dev shell) with smoke evidence on changed views/IPC; if the target OS/shell is unavailable, record it as not run/residual risk |
| Mobile app | mobile bundle builds and launches on a simulator/emulator or device with smoke/e2e evidence on changed flows; if no device/simulator lane is available, record it as not run/residual risk |

If no browser/preview capability exists for visual evidence, record visual verification as not run/residual risk and use the strongest available artifact without claiming visual verification.

## 8. Optional verification ledger

Do not impose a global ledger on every repo. Use one only when a project has enough high-value invariants to make staleness tracking useful.

A minimal ledger row:

```text
id  kind  property  covers  command  level  status  checked_at  commit  covers_hash
```

Suggested values:

- `kind`: `unit`, `integration`, `property`, `fuzz`, `visual`, `migration`, `deploy`, `waiver`
- `level`: `exhaustive`, `bounded`, `sampled`, `inspection`
- `covers`: files, schema objects, or behavior surface covered
- `covers_hash`: hash of covered inputs, used only to detect staleness

Rules:

- A stale ledger entry means the evidence may no longer apply; it does not prove the system is broken.
- Waivers require owner, reason, scope, and expiry/revisit date. A waiver is explicit risk acceptance, not verification.
- Ledger commands are executable trust boundaries. Never run a ledger in an untrusted repository without reading every command first.
- If the ledger adds more maintenance cost than risk reduction, delete it. It is a tool, not a religion.

## 9. Fresh-eyes review trigger

Use independent review when available for T3 work, broad refactors, or changes where the author is uncertain. This is the canonical brief for review tasks; implementation delegation uses the broader writing-lane brief in `references/agent-ops.md`. The review brief must include:

```text
Goal:
Scope/files:
Known constraints:
Invariants:
Evidence already gathered:
Exact review question:
Out of scope:
```

Reviewer findings are not commands. Resolve each as accepted, rejected, or deferred with a reason. Retest after every accepted fix. If no independent reviewer exists, perform a self-review and label it as such.

## 10. Done evidence report

Use this evidence block inside the final report for T1+ work; it replaces the evidence fields in the normal concise report while keeping `Result` and `Changed`:

```text
Measured:
- command or artifact evidence: result
Inferred:
- conclusion supported by inspection or partial evidence
Guess/open:
- unresolved uncertainty
Not run/skipped:
- check: reason
Risk:
- remaining risk or rollback note
```

Never fill `Measured` with claims that were not measured. If only build/lint ran, say exactly that. If runtime behavior was verified, name the artifact or environment.
