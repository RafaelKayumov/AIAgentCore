#!/usr/bin/env bash
#
# ai-agent-core installer.
#   --global                         compile + install all enabled global entry points
#     --only <id1,id2>               install only the given harness ids
#     --all                          include opt-in harnesses too
#   --list                           print the harness matrix (id, path, delivery, status)
#   --project <path>                 inject core rules + memory bank into <path>/.ai/
#   --memory-bank <mode>             committed|transient|none (default: transient; with --project)
#   --core-root <path>               canonical install root for references (default: ~/.ai-core)
#   --update                         git pull --rebase + recompile + refresh global targets
#
# The harness matrix (paths, delivery modes, enabled flags) lives in
# Source/harnesses.json; scripts/harnesses.py reads it for list/install.
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
COMPILE_PY="$REPO_ROOT/scripts/compile.py"
HARNESSES_PY="$REPO_ROOT/scripts/harnesses.py"
DIST_DIR="$REPO_ROOT/Distributable"
# Literal `~` (not $HOME) so generated refs match compile.py's default and
# stay machine-independent; `make install-global` then never drifts vs `make validate`.
CORE_ROOT="${AI_CORE_ROOT:-~/.ai-core}"

usage() {
  cat <<'EOF'
Usage: ./scripts/install.sh [OPTIONS]

Actions (mutually exclusive):
  --global               Compile + install all enabled global entry points
  --list                 Print the harness matrix (id, path, delivery, status)
  --project <path>       Inject core rules + memory bank into <path>/.ai/
  --update               git pull --rebase, recompile, refresh global targets

Modifiers (with --global or --update):
  --only <id1,id2>       Install only the given harness ids (comma-separated)
  --all                  Include opt-in harnesses (default: enabled_by_default only)

Other:
  --memory-bank <mode>   committed|transient|none (default: transient; with --project)
  --core-root <path>     Canonical install root for absolute refs (default: ~/.ai-core)
  --help, -h             Show this message

Examples:
  ./scripts/install.sh --global
  ./scripts/install.sh --global --only codex,gemini-cli
  ./scripts/install.sh --list
  ./scripts/install.sh --project /path/to/my-app --memory-bank transient
  ./scripts/install.sh --update
EOF
}

compile() {
  local only="${1:-}" all="${2:-}"
  echo "==> Compiling Distributable/ from Source/"
  local args=(--ref-root "$CORE_ROOT/Distributable")
  [ -n "$only" ] && args+=(--only "$only")
  [ -n "$all" ] && args+=(--all)
  python3 "$COMPILE_PY" "${args[@]}"
}

# Copy $1 -> $2 without overwriting an existing file.
copy_no_clobber() {
  local src="$1" dst="$2"
  if [ -e "$dst" ]; then
    echo "    kept:    $dst"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  cp "$src" "$dst"
  echo "    created: $dst"
}

# Append each line to a .gitignore unless it is already present (idempotent).
append_gitignore() {
  local gi="$1"; shift
  local line
  # Never glue the first appended line to an existing final line.
  if [ -s "$gi" ] && [ -n "$(tail -c 1 "$gi")" ]; then
    printf '\n' >> "$gi"
  fi
  for line in "$@"; do
    if ! grep -qxF "$line" "$gi" 2>/dev/null; then
      printf '%s\n' "$line" >> "$gi"
      echo "    gitignored: $line"
    fi
  done
}

install_global() {
  local only="${1:-}" all="${2:-}"
  compile "$only" "$all"
  local extra=()
  [ -n "$only" ] && extra+=(--only "$only")
  [ -n "$all" ] && extra+=(--all)
  python3 "$HARNESSES_PY" install-global "${extra[@]}"
}

install_project() {
  local path="$1" mode="$2"
  if [ ! -d "$path" ]; then
    echo "error: project path not found: $path" >&2
    exit 1
  fi
  local ai_core="$path/.ai/core"
  local ai_state="$path/.ai/state"

  echo "==> Injecting core rules into $ai_core (project-root-relative refs)"
  python3 "$COMPILE_PY" --out "$ai_core" --ref-root ".ai/core" --all

  echo "==> Copying root-level entry points (so tools auto-discover them)"
  while IFS= read -r f; do
    if [ -n "$f" ]; then
      copy_no_clobber "$ai_core/$f" "$path/$f"
      # Keep only the project-root copy: a duplicate inside .ai/core/ would
      # resolve root-relative imports against its own subdirectory.
      rm -f "$ai_core/$f"
    fi
  done < <(python3 "$HARNESSES_PY" root-dist-files)

  echo "==> Installing project-scoped subagents"
  python3 "$HARNESSES_PY" install-project-agents "$path" --dist "$ai_core"

  case "$mode" in
    committed)
      echo "==> Initializing memory bank (committed + transient)"
      copy_no_clobber "$REPO_ROOT/Source/memory-bank/PROJECT_CONTEXT.md" "$ai_state/PROJECT_CONTEXT.md"
      copy_no_clobber "$REPO_ROOT/Source/memory-bank/DECISIONS.md" "$ai_state/DECISIONS.md"
      copy_no_clobber "$REPO_ROOT/Source/memory-bank/ADR-TEMPLATE.md" "$ai_state/decisions/ADR-TEMPLATE.md"
      copy_no_clobber "$REPO_ROOT/Source/memory-bank/ACTIVE_PLAN.md" "$ai_state/ACTIVE_PLAN.md"
      copy_no_clobber "$REPO_ROOT/Source/memory-bank/HANDOFF_LOG.md" "$ai_state/HANDOFF_LOG.md"
      echo
      echo "==> Commit these (add to Git):"
      echo "    $ai_state/PROJECT_CONTEXT.md"
      echo "    $ai_state/DECISIONS.md"
      echo "    $ai_state/decisions/"
      echo "==> Gitignore (transient state)"
      append_gitignore "$path/.gitignore" \
        ".ai/state/ACTIVE_PLAN.md" \
        ".ai/state/HANDOFF_LOG.md" \
        ".ai/state/HANDOFF_LOG-*.md"
      ;;
    transient)
      echo "==> Initializing memory bank (transient only)"
      copy_no_clobber "$REPO_ROOT/Source/memory-bank/ACTIVE_PLAN.md" "$ai_state/ACTIVE_PLAN.md"
      copy_no_clobber "$REPO_ROOT/Source/memory-bank/HANDOFF_LOG.md" "$ai_state/HANDOFF_LOG.md"
      echo
      echo "==> Gitignore (transient state)"
      append_gitignore "$path/.gitignore" \
        ".ai/state/ACTIVE_PLAN.md" \
        ".ai/state/HANDOFF_LOG.md" \
        ".ai/state/HANDOFF_LOG-*.md"
      ;;
    none)
      echo "==> Skipping memory bank (--memory-bank none)"
      ;;
    *)
      echo "error: invalid --memory-bank mode: $mode (expected committed|transient|none)" >&2
      exit 1
      ;;
  esac
}

update() {
  local only="${1:-}" all="${2:-}"
  echo "==> Pulling latest (git pull --rebase)"
  if ! git -C "$REPO_ROOT" remote -v 2>/dev/null | grep -q .; then
    echo "error: no git remote configured — cannot --update" >&2
    exit 1
  fi
  if ! git -C "$REPO_ROOT" diff --quiet --exit-code \
     || ! git -C "$REPO_ROOT" diff --cached --quiet --exit-code; then
    echo "error: working tree has uncommitted changes — commit or stash before --update" >&2
    exit 1
  fi
  git -C "$REPO_ROOT" pull --rebase
  install_global "$only" "$all"
}

main() {
  local mode="transient"
  local project="" only="" all=""
  local do_global="" do_update="" do_list=""

  while [ $# -gt 0 ]; do
    case "$1" in
      --global) do_global=1; shift ;;
      --list) do_list=1; shift ;;
      --project) shift; [ $# -ge 1 ] || { usage; exit 1; }; project="$1"; shift ;;
      --memory-bank) shift; [ $# -ge 1 ] || { usage; exit 1; }; mode="$1"; shift ;;
      --core-root) shift; [ $# -ge 1 ] || { usage; exit 1; }; CORE_ROOT="$1"; shift ;;
      --only) shift; [ $# -ge 1 ] || { usage; exit 1; }; only="$1"; shift ;;
      --all) all=1; shift ;;
      --update) do_update=1; shift ;;
      --help | -h) usage; exit 0 ;;
      *) usage; exit 1 ;;
    esac
  done

  local actions=0
  [ -n "$do_global" ] && actions=$((actions+1))
  [ -n "$do_update" ] && actions=$((actions+1))
  [ -n "$do_list" ]   && actions=$((actions+1))
  [ -n "$project" ]   && actions=$((actions+1))
  if [ "$actions" -gt 1 ]; then
    echo "error: --global, --list, --project, and --update are mutually exclusive" >&2
    exit 1
  fi
  if [ "$actions" -eq 0 ]; then
    usage
    exit 1
  fi
  if [ -n "$only" ] && [ -n "$all" ]; then
    echo "error: --only and --all are mutually exclusive" >&2
    exit 1
  fi
  if [ -n "$project" ] && { [ -n "$only" ] || [ -n "$all" ]; }; then
    echo "error: --only and --all are not supported with --project; project injection compiles all entry points" >&2
    exit 1
  fi

  if [ -n "$do_list" ]; then python3 "$HARNESSES_PY" list; exit 0; fi
  if [ -n "$do_update" ]; then update "$only" "$all"; exit 0; fi
  if [ -n "$do_global" ]; then install_global "$only" "$all"; exit 0; fi
  install_project "$project" "$mode"
}

main "$@"
