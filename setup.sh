#!/usr/bin/env bash
# setup.sh - personalize the tdvorak-fullstack skill.
#
# Modes:
#   ./setup.sh                          interactive questionnaire (user-driven)
#   ./setup.sh --config customize.yml   non-interactive, answers from file (agent-driven)
#   ./setup.sh --stock                  emit the skill unmodified
#
# Flags:
#   --out DIR        output directory (default: ./dist/<skill-name>)
#   --install        copy the result into detected agent skills directories
#   --yes            skip the final confirmation
#   -h, --help       show this help
#
# Requires: bash, sed, awk, python3.

set -euo pipefail
cd "$(dirname "$0")"

CONFIG=""
STOCK=0
DO_INSTALL=0
ASSUME_YES=0
OUT_DIR=""

while [ $# -gt 0 ]; do
  case "$1" in
    --config)    CONFIG="${2:?--config needs a file}"; shift 2 ;;
    --stock)     STOCK=1; shift ;;
    --install)   DO_INSTALL=1; shift ;;
    --yes|-y)    ASSUME_YES=1; shift ;;
    --out)       OUT_DIR="${2:?--out needs a dir}"; shift 2 ;;
    -h|--help)   sed -n '2,15p' "$0"; exit 0 ;;
    *)           echo "unknown flag: $1" >&2; exit 2 ;;
  esac
done

# ---------- answers ----------
SKILL_NAME="tdvorak-fullstack"
AUTHOR_NAME="Your Name"
AUTHOR_EMAIL="you@example.com"
GITHUB_HANDLE="your-github-username"
MEMORY_REMOTE=""          # e.g. github.com/you/agent-memory
STACK_FRONTEND="react"    # react | solidjs | nextjs | none
STACK_BACKEND="go"        # go | node | python | none
STACK_DB="postgres"       # postgres | mysql | sqlite | none
STACK_CACHE="dragonfly"   # dragonfly | redis | none
STACK_MOBILE="false"      # true | false
STACK_DESKTOP="none"      # wails | tauri | none
INSTALL_TO="auto"

load_config() {
  # minimal flat-YAML reader: `key: value` (no nesting), # comments, blank lines
  while IFS= read -r line; do
    line="${line%%#*}"
    [ -z "${line// /}" ] && continue
    key="${line%%:*}"; key="${key// /}"
    val="${line#*:}"; val="$(printf '%s' "$val" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//; s/^"//; s/"$//')"
    upper_key="$(printf '%s' "$key" | tr '[:lower:]' '[:upper:]')"
    case "$key" in
      skill_name|author_name|author_email|github_handle|memory_remote|stack_frontend|stack_backend|stack_db|stack_cache|stack_mobile|stack_desktop|install_to)
        printf -v "$upper_key" '%s' "$val" ;;
      *) echo "warning: ignoring unknown key '$key'" >&2 ;;
    esac
  done < "$1"
}

ask() { # ask <var> <prompt> <default>
  local var="$1" prompt="$2" default="$3" reply
  printf '%s [%s]: ' "$prompt" "$default" >&2
  read -r reply || reply=""
  printf -v "$var" '%s' "${reply:-$default}"
}

if [ "$STOCK" -eq 1 ]; then
  :
elif [ -n "$CONFIG" ]; then
  [ -f "$CONFIG" ] || { echo "config not found: $CONFIG" >&2; exit 1; }
  load_config "$CONFIG"
else
  echo "Personalize tdvorak-fullstack (enter keeps the default)." >&2
  ask SKILL_NAME      "Skill name"                       "$SKILL_NAME"
  ask AUTHOR_NAME     "Commit author name"               "$AUTHOR_NAME"
  ask AUTHOR_EMAIL    "Commit author email"              "$AUTHOR_EMAIL"
  ask GITHUB_HANDLE   "GitHub handle (PR comment footer)" "$GITHUB_HANDLE"
  ask MEMORY_REMOTE   "Private memory remote (empty=local only)" "${MEMORY_REMOTE:-none}"
  [ "$MEMORY_REMOTE" = "none" ] && MEMORY_REMOTE=""
  ask STACK_FRONTEND  "Frontend (react|solidjs|nextjs|none)"   "$STACK_FRONTEND"
  ask STACK_BACKEND   "Backend (go|node|python|none)"          "$STACK_BACKEND"
  ask STACK_DB        "Database (postgres|mysql|sqlite|none)"  "$STACK_DB"
  ask STACK_CACHE     "Cache (dragonfly|redis|none)"           "$STACK_CACHE"
  ask STACK_MOBILE    "Mobile e2e row (true|false)"            "$STACK_MOBILE"
  ask STACK_DESKTOP   "Desktop (wails|tauri|none)"             "$STACK_DESKTOP"
fi

# ---------- stack table ----------
TABLE_FILE="$(mktemp)"
{
  echo "<!-- STACK-TABLE-START -->"
  echo "| Layer | Default | Skill |"
  echo "|---|---|---|"
  case "$STACK_FRONTEND" in
    react)   echo "| Frontend | **React 19 + Vite + TS strict + Tailwind v4 + shadcn/ui** (\`pnpm\` primary / \`npm\`) | \`react-expert\`, \`vercel-react-best-practices\` |"
             echo "| Frontend (alt) | **SolidJS + Vite** - only when user explicitly asks; never mix with React | \`solidjs-expert\` |" ;;
    solidjs) echo "| Frontend | **SolidJS + Vite** - only when user explicitly asks; never mix with React | \`solidjs-expert\` |"
             echo "| Frontend (alt) | **React 19 + Vite + TS strict + Tailwind v4 + shadcn/ui** | \`react-expert\`, \`vercel-react-best-practices\` |" ;;
    nextjs)  echo "| Frontend | **Next.js App Router + TS strict + Tailwind v4 + shadcn/ui** | \`nextjs-developer\` |" ;;
  esac
  case "$STACK_BACKEND" in
    go)     echo "| Backend | **Go + Gin**, \`zap\`/\`slog\` logging, small packages, CGO-free | \`golang-pro\`, \`go-expert\` |" ;;
    node)   echo "| Backend | **Node + Fastify/Express**, strict TS | \`javascript-pro\`, \`typescript-pro\` |" ;;
    python) echo "| Backend | **Python + FastAPI**, type-annotated, async | \`fastapi-expert\`, \`python-pro\` |" ;;
  esac
  case "$STACK_DB" in
    postgres) echo "| DB | **PostgreSQL + goose** (versioned migrations) + **sqlc** (or handwritten \`pgx/v5\`) | \`postgres-pro\`, \`neon-postgres\`, \`sql-pro\` |" ;;
    mysql)    echo "| DB | **MySQL** - versioned migrations only | \`sql-pro\` |" ;;
    sqlite)   echo "| DB | **SQLite** - versioned migrations only | \`sql-pro\` |" ;;
  esac
  case "$STACK_CACHE" in
    dragonfly) echo "| Cache | **DragonflyDB** primary; **Redis** second option when Dragonfly lacks a needed module | \`database-optimizer\` |" ;;
    redis)     echo "| Cache | **Redis** | \`database-optimizer\` |" ;;
  esac
  cat <<'ROWS'
| Auth | **Better Auth** (cookie sessions; TS auth edge with Go session verification, or Go-native cookie sessions for single-binary Go apps); Neon Auth only if opted out of local | `secure-code-guardian`, `security-reviewer` |
| Billing | `stripe-kv-sync` + `t3dotgg/stripe-recommendations` (Stripe authoritative, KV normalized cache; TS billing edge sole KV writer in split mode, or Go-native equivalent; never ad-hoc) | `stripe-kv-sync` |
| API contract | **OpenAPI** single source of truth -> generated TS client + types | `api-designer` |
| Infra / Edge | **Docker Compose** + **Ployz / Dokploy / Traefik** where already used or authorized; **Cloudflare** via beta `cf` CLI (Cloudflare's CLI, not Cloud Foundry) when configured | `devops-engineer` |
ROWS
  if [ "$STACK_DESKTOP" = "wails" ] && [ "$STACK_MOBILE" = "true" ]; then
    echo "| Desktop / Mobile | **Wails** (default) or **Tauri v2**; **React Native + Expo** | \`wails\`, \`tauri-v2\`, \`react-native-expert\` |"
  elif [ "$STACK_DESKTOP" = "wails" ]; then
    echo "| Desktop | **Wails** (Go+Web) | \`wails\` |"
  elif [ "$STACK_DESKTOP" = "tauri" ]; then
    echo "| Desktop | **Tauri v2** (Rust+Web) | \`tauri-v2\` |"
  fi
  if [ "$STACK_MOBILE" = "true" ] && [ "$STACK_DESKTOP" != "wails" ]; then
    echo "| Mobile | **React Native + Expo** | \`react-native-expert\` |"
  fi
  cat <<'ROWS'
| E2E | **Playwright** (web/Electron), **Maestro** (mobile), **tauri-driver** (Tauri) | `playwright-expert` |
| Task / Env / Git | **just** (`justfile`), **direnv** (`.envrc`), **worktrunk** (`wt`) when present, harness-native worktree tools, **Bruno** (`bruno/`) | `cli-developer` |
| CI (local + remote) | **act** + **actionlint** + **shellcheck**; **KERN** (`kern` CLI + MCP) is the preferred CI overlay when already configured (`kern exec` for heavy builds); otherwise use repo-native CI | `kern-offload`, `kern-ops` |
| Dep & Security | **HEXU** (`hexu.tdvorak.dev`) when already configured/authorized + **Renovate** (self-hosted, 7d `minimumReleaseAge`); **gitleaks** + **govulncheck**/**OSV** + **Semgrep** + **trivy** + **ZAP** where proportionate | `security-reviewer`, `security-audit` |
| Observability | **Rustrak** (errors), **Maple** (OTLP/HTTP traces), **Rybbit** (analytics), **Beszel** (uptime) | - |
| Quality / TUI / UI | **oxlint** (anti-slop) + **oxfmt** + **golangci-lint** + **desloppify**; **BubbleTea**; **Boneyard**; **Probo** (on demand) | `desloppify`, `web-design-guidelines` |
ROWS
  echo "<!-- STACK-TABLE-END -->"
} > "$TABLE_FILE"

# ---------- generate ----------
[ -n "$OUT_DIR" ] || OUT_DIR="./dist/$SKILL_NAME"
mkdir -p "$OUT_DIR"
cp -R references "$OUT_DIR/"

awk -v tf="$TABLE_FILE" '
  /<!-- STACK-TABLE-START -->/ { print; while ((getline l < tf) > 0) { if (l !~ /STACK-TABLE-(START|END)/) print l } close(tf); skip=1; next }
  /<!-- STACK-TABLE-END -->/ { skip=0; print; next }
  skip==0 { print }
' SKILL.md > "$OUT_DIR/SKILL.md"
rm -f "$TABLE_FILE"

# Safe literal substitution (avoids sed delimiter/backreference injection)
python3 - "$OUT_DIR/SKILL.md" "$OUT_DIR/references/architecture.md" "$SKILL_NAME" "$AUTHOR_NAME" "$AUTHOR_EMAIL" "$GITHUB_HANDLE" "$MEMORY_REMOTE" "$STACK_FRONTEND" <<'PY'
import pathlib, re, sys

skill_path, arch_path, skill_name, author_name, author_email, gh_handle, mem_remote, frontend = sys.argv[1:9]
txt = pathlib.Path(skill_path).read_text(encoding="utf-8")
txt = re.sub(r"^name:\s*.*$", f"name: {skill_name}", txt, count=1, flags=re.M)
txt = txt.replace("Authored By: TDvorak <info@tdvorak.dev>", f"Authored By: {author_name} <{author_email}>")
txt = txt.replace("@Dvorinka", f"@{gh_handle}")
if mem_remote:
    txt = txt.replace("`github.com/Dvorinka/agent-memory`, branch `main`", f"`{mem_remote}`, branch `main`")
else:
    txt = txt.replace(" (private remote `github.com/Dvorinka/agent-memory`, branch `main`)", "")
pathlib.Path(skill_path).write_text(txt, encoding="utf-8")

arch = pathlib.Path(arch_path).read_text(encoding="utf-8")
priority_line = "**React is priority. SolidJS is secondary, only when user explicitly requests. Never mix in one project.**"
if frontend == "solidjs":
    arch = arch.replace(priority_line, "**SolidJS is the configured frontend. Never mix React and SolidJS in one project.**")
elif frontend == "none":
    arch = arch.replace(priority_line + "\n", "")
pathlib.Path(arch_path).write_text(arch, encoding="utf-8")
PY

# ---------- install ----------
install_skill() {
  local parent="$1"
  mkdir -p "$parent"
  rm -rf "${parent:?}/${SKILL_NAME:?}"
  cp -R "$OUT_DIR" "$parent/$SKILL_NAME"
  echo "installed -> $parent/$SKILL_NAME"
}

if [ "$DO_INSTALL" -eq 1 ]; then
  if [ "$ASSUME_YES" -eq 0 ] && [ -t 0 ]; then
    printf 'Install %s into agent skills directories? [y/N] ' "$SKILL_NAME" >&2
    read -r reply
    case "$reply" in y|Y|yes) ;; *) DO_INSTALL=0 ;; esac
  fi
fi

if [ "$DO_INSTALL" -eq 1 ]; then
  if [ "$INSTALL_TO" = "auto" ]; then
    for d in "$HOME/.agents/skills" "$HOME/.config/devin/skills" "$HOME/.claude/skills" "$HOME/.codex/skills" "$HOME/.cursor/skills" "$HOME/.codeium/windsurf/skills" "$HOME/.copilot/skills" "$HOME/.gemini/config/skills"; do
      [ -d "$(dirname "$d")" ] && install_skill "$d"
    done
  else
    IFS=',' read -ra DIRS <<< "$INSTALL_TO"
    for d in "${DIRS[@]}"; do install_skill "$d"; done
  fi
fi

echo
echo "Done: $OUT_DIR"
echo "  skill name : $SKILL_NAME"
echo "  author     : $AUTHOR_NAME <$AUTHOR_EMAIL>"
echo "  stack      : frontend=$STACK_FRONTEND backend=$STACK_BACKEND db=$STACK_DB cache=$STACK_CACHE mobile=$STACK_MOBILE desktop=$STACK_DESKTOP"
[ "$DO_INSTALL" -eq 1 ] || echo "  (rerun with --install to copy into agent skills directories)"
