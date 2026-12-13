# Go DB tests (dbtest)

Standard pattern for PostgreSQL-backed Go tests (`-tags=dbtest`). Read before writing or running DB-backed Go tests.

## Recipe

- Run throwaway Postgres in Docker (e.g., lane-unique `<app>-<lane>-db` on a lane-unique non-conflicting localhost port; share one container only for intentionally serialized lanes). Create a **per-lane database** (`<app>_b4test`, `<app>_b9test`) when multiple worktrees or lanes run concurrently so parallel runs never collide on rows or triggers.
- Gate heavy DB tests behind `//go:build dbtest` and wire `DATABASE_URL_TEST` explicitly via `.envrc` (direnv) or a `just` recipe rather than ad-hoc shell exports. Keep committed `.envrc` files secret-free: use only a non-secret loopback/throwaway local DSN (for example local Docker/socket auth), and load any credentialed test DSN from an ignored `.env`/secret file or secret-manager-backed environment.
- Separate ultra-heavy real-data import fixtures into dedicated test names so routine local verification can skip them cleanly (`-skip TestLiveDB...Import`) while CI or dedicated runs execute the full dataset.
- Open one shared `pgxpool` per test package (`livePool()` helper) and clean/isolate per test case via unique IDs or rollback scopes.
- Set `TMPDIR` / `GOTMPDIR` under `$PWD/.cache/go-tmp` or `$HOME/.cache/gotmp` when `/tmp` tmpfs is small.

## pgx gotchas (proven in production)

- **`[]byte` param -> `bytea` -> `jsonb` insert fails.** Cast or pass `string` so `pgx` transmits text that PostgreSQL `jsonb` accepts cleanly.
- **Placeholder reused across `jsonb` and text contexts:** A `$N` parameter pinned to `jsonb` by an `INSERT` target column breaks `nullif($N, '')` in a subsequent expression. Pass two separate parameters.
- **Correlated subqueries require explicit outer aliases** (e.g. `i.document_id = $1`, never ambiguous `d.id = $1`). A wrong alias silently sums across the whole table.
- **Serialization locks (`pg_advisory_xact_lock`)**: never hold sequence/numbering locks across slow external I/O or multi-minute import loops.

## Migration numbering discipline (goose)

- Multiple concurrent branches collide on sequential goose migration numbers - inspect open PRs and worktrees before picking a migration number, and renumber cleanly before merge if another lane claimed the number.
- Verify restored dumps: `pg_restore` can land a `goose_db_version` row ahead of actual DDL when partial errors occur. After any restore/clone, diff declared migrations against `information_schema` (`just check-migrations` or `scripts/check-migrations.mjs`) before trusting the database.
- Terminate active backends before drop/recreate restores so `dropdb` does not fail with an active-connections error before `createdb`.
- FK hardening order on populated tables: `ADD CONSTRAINT ... NOT VALID` -> clean orphaned rows in the same migration -> `VALIDATE CONSTRAINT`.
- Ship hot-path index changes with `EXPLAIN (ANALYZE)` evidence on production-shaped row counts rather than guessing.
