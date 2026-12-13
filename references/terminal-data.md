# Terminal Data Stack (Agent Guide)

Tools: `rg` (search), `fd` (find), `jq` (JSON), `yq` (YAML), `yamllint` (YAML lint), `fzf` (select), `stow` (dotfiles), TOON (LLM-optimized JSON). Python extras: `sqlglot` in `~/.local/venvs/py-tools/bin/python`, system PyYAML in `/usr/bin/python3` (do not assume bare `python` or PATH `python3` has PyYAML).

## Token Efficiency (mandatory)
On every coding task, invoke `ponytail` (default `full`) — shortest working diff, YAGNI. When user asks for less tokens / brief / caveman: also invoke `caveman`, `caveman-commit`, `caveman-review`.

## Core Principle
Always use pipelines for bulk search, extraction, and filtering: `input → filter → transform → select → output`. Directly reading targeted files is still expected for code comprehension before editing (`references/execution-discipline.md`), rather than blind full-tree browsing.

## Tools

| Tool | Use | Example |
|---|---|---|
| `rg` | search content | `rg "userId"`, `rg "error" -g "*.go"` |
| `fd` | find files/dirs | `fd main.go`, `fd -e json`, `fd -t d` |
| `jq` | parse/filter JSON | `jq '.users[] \| .email'`, `jq 'length'` |
| `yq` | parse/edit YAML | `yq '.databases[].name' f.yaml`, `yq -i '.a.b = 1' f.yaml` |
| `yamllint` | lint YAML | `yamllint -d relaxed f.yaml` |
| `fzf` | interactive select | `fd \| fzf`, `rg "TODO" \| fzf` |
| `stow` | link dotfiles | `stow zsh` |
| TOON | compress JSON for LLMs | `cat data.json \| toon` |

## TOON
- Reduce JSON size; prepare structured data for LLMs.
- Prefer an installed `toon` binary. If it is absent and execution/installation is explicitly approved, use an exact vetted pin: `npm exec --yes --package=@toon-format/cli@4.4.0 -- toon input.json -o output.toon`.
- stdin: `cat data.json | toon` (or the same pinned `npm exec` form)
- decode: `toon --decode input.toon`

## Pipelines (primary usage)
```
rg "user" | fzf                              # search → select
fd | fzf | xargs code                        # find → open
cat data.json | jq '.users'                  # JSON → filter
cat data.json | jq '.users' | toon                  # JSON → TOON
cat data.toon | toon --decode | jq                  # TOON → JSON
```

## Install/bootstrap (only when explicitly approved)
Use installed tools first; do not install merely because a task might benefit. When host bootstrap is explicitly approved, prefer signed system packages for distro tools and exact vetted pins for mutable package-registry artifacts. Prefer project-local dependencies when a repo uses a package repeatedly.

```
pipx install yamllint==1.38.0            # YAML lint CLI
python3 -m venv ~/.local/venvs/py-tools  # shared scripting venv
~/.local/venvs/py-tools/bin/pip install sqlglot==30.38.0  # add pyyaml==6.0.3 only if system /usr/bin/python3 lacks it
npm install -g @toon-format/cli@4.4.0    # or use the pinned npm exec form above
```

Distro/brew packages (`ripgrep`, `fd-find`, `jq`, `fzf`, `stow`, `yq`) come from the host's signed package-manager channel; verify `command -v` and `--version` afterward. Never use unversioned `npx`, `npm install -g`, `pipx install`, or `pip install` examples as routine guidance.

System python is PEP 668 externally-managed: `pip install` fails. Use `pipx` for CLI tools, the `py-tools` venv for libraries.

## Structured-file discipline (mandatory)

Structured files get structured tools. Never edit or splice multi-line YAML/JSON blocks with regex or line offsets — indentation, anchors, and duplicate keys make it silently wrong. Past failure mode: regex-spliced `tables:` block produced an indent offset and a duplicated key, caught only by luck.

1. **Edit:** `yq -i` for YAML, `jq`/`yq -o=json` for JSON, or a short script through `yaml.safe_load`/`yaml.safe_dump` (PyYAML via `/usr/bin/python3`, or install PyYAML into `~/.local/venvs/py-tools` and call its explicit interpreter path).
2. **Verify after every programmatic edit:** re-parse the result (`yq e '.' f.yaml` first, or `/usr/bin/python3 -c "import yaml,sys; yaml.safe_load(open(sys.argv[1]))" f.yaml`) before commit. Lint too (`yamllint`) when the file ships.
3. **Preserve semantics, not just syntax:** comments and human-written fields (`purpose:`) survive `yq`/`yaml.safe_load` — yq round-trips comments; PyYAML does not. Prefer `yq` for files humans annotate.
4. **An error is not absence.** `command -v` the tool and read stderr before concluding a module/tool is missing — a parse failure on an invalid file is not "no pyyaml". Never suppress stderr with `2>/dev/null` on the diagnostic run you are about to judge.

## SQL inspection — never regex-parse

Regex over migrations produces plausible garbage: multi-line `CHECK` constraints leak fake columns (`OR`, literals), duplicate names multiply via constraint joins. Both shipped once.

Preferred order:

1. **Ephemeral engine** — `docker run --rm -d --name <lane>-pg -e POSTGRES_PASSWORD=postgres -p 127.0.0.1:<lane-port>:5432 postgres:17` (stop with `docker stop <lane>-pg` when done; disposable local schema inspection only — never load production dumps or secrets), apply migrations, query `information_schema.columns` + `pg_class.reltuples`. Real schema, zero parsing. Cheapest source of truth when the real DB is unreachable.
2. **sqlglot** — `~/.local/venvs/py-tools/bin/python`; real parse tree (`sqlglot.parse(sql, dialect="postgres")`), not regex.
3. **Regex** — only for a rough inventory, never for column-level truth. Mark output as approximate.

Join dedup: constraint metadata fans out per-column; dedupe on `(table, column)` and prefer `PK > UNIQUE > FK` labels.

## Rules
- Prefer `rg` over grep. Prefer `fd` over find.
- Always `jq` for JSON (never raw). Always `yq` for YAML (never regex/line-splice).
- `fzf` for selection instead of manual scanning.
- Convert large/repetitive JSON → TOON before LLM usage.
- Compose tools in pipelines for bulk search, extraction, and filtering.

## Anti-Patterns
`grep`/`find` usage, manual bulk scanning where `rg`/`fd`/`jq`/`yq` fits, sending raw JSON to LLMs, loading large JSON without filtering.

## Goal
Fast navigation + structured data handling + minimal token usage.
