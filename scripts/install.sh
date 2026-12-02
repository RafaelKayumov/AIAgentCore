#!/usr/bin/env bash
#
# ai-agent-core installer.
#   --global                         compile + symlink global entry points
#   --project <path>                 inject core rules + memory bank into <path>/.ai/
#   --memory-bank <mode>             committed|transient|none (default: transient; with --project)
#   --core-root <path>               canonical install root for references (default: ~/.ai-core)
#   --update                         git pull --rebase + recompile + refresh symlinks
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
COMPILE_PY="$REPO_ROOT/scripts/compile.py"
DIST_DIR="$REPO_ROOT/Distributable"
# Literal `~` (not $HOME) so generated refs match compile.py's default and
# stay machine-independent; `make install-global` then never drifts vs `make validate`.
CORE_ROOT="${AI_CORE_ROOT:-~/.ai-core}"

usage() {
  cat <<'EOF'
Usage: ./scripts/install.sh [OPTIONS]

Options:
  --global               Compile + symlink global entry points (CLAUDE.md, AGENTS.md)
  --project <path>       Inject core rules + memory bank into <path>/.ai/
  --memory-bank <mode>   committed|transient|none (default: transient; with --project)
  --core-root <path>     Canonical install root for absolute refs (default: ~/.ai-core)
  --update               git pull --rebase, recompile, refresh global symlinks
  --help, -h             Show this message

Examples:
  ./scripts/install.sh --global
  ./scripts/install.sh --project /path/to/my-app --memory-bank transient
  ./scripts/install.sh --update
EOF
}

compile() {
  echo "==> Compiling Distributable/ from Source/"
  python3 "$COMPILE_PY" --ref-root "$CORE_ROOT/Distributable"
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
  for line in "$@"; do
    if ! grep -qxF "$line" "$gi" 2>/dev/null; then
      printf '%s\n' "$line" >> "$gi"
      echo "    gitignored: $line"
    fi
  done
}

# Symlink $1 -> $2, backing up any pre-existing non-matching file.
link_file() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    if [ "$(readlink "$dst" 2>/dev/null || true)" = "$src" ]; then
      echo "    ok (already linked): $dst"
      return 0
    fi
    local backup="$dst.bak.$(date +%s)"
    mv "$dst" "$backup"
    echo "    backed up existing: $dst -> $backup"
  fi
  ln -s "$src" "$dst"
  echo "    linked: $dst -> $src"
}

link_global() {
  echo "==> Linking global entry points"
  link_file "$DIST_DIR/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
  link_file "$DIST_DIR/AGENTS.md" "$HOME/.config/opencode/AGENTS.md"
  # DSH loads ~/.dsh/AGENTS.md and ~/.agents/AGENTS.md as ONE user-global candidate
  # group and deduplicates identical trimmed content, so linking both to the same
  # file renders once. ~/.agents/ also serves the emerging cross-agent standard.
  link_file "$DIST_DIR/AGENTS.md" "$HOME/.dsh/AGENTS.md"
  link_file "$DIST_DIR/AGENTS.md" "$HOME/.agents/AGENTS.md"
  echo
  echo "==> Cursor / Windsurf global setup"
  echo "  Cursor:   Settings → Rules → User Rules → paste the file: $DIST_DIR/.cursorrules"
  echo "  Windsurf: create ~/.codeium/windsurf/memories/global_rules.md from: $DIST_DIR/.windsurfrules"
  echo "  These reference $CORE_ROOT/Distributable/_shared/ which exists on this machine."
}

install_global() {
  compile
  link_global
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
  python3 "$COMPILE_PY" --out "$ai_core" --ref-root ".ai/core"

  echo "==> Linking root-level entry points (so tools auto-discover them)"
  copy_no_clobber "$ai_core/CLAUDE.md" "$path/CLAUDE.md"
  copy_no_clobber "$ai_core/AGENTS.md" "$path/AGENTS.md"
  copy_no_clobber "$ai_core/.cursorrules" "$path/.cursorrules"
  copy_no_clobber "$ai_core/.windsurfrules" "$path/.windsurfrules"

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
  compile
  link_global
}

main() {
  local mode="transient"
  local project="" do_global="" do_update=""

  while [ $# -gt 0 ]; do
    case "$1" in
      --global) do_global=1; shift ;;
      --project) shift; [ $# -ge 1 ] || { usage; exit 1; }; project="$1"; shift ;;
      --memory-bank) shift; [ $# -ge 1 ] || { usage; exit 1; }; mode="$1"; shift ;;
      --core-root) shift; [ $# -ge 1 ] || { usage; exit 1; }; CORE_ROOT="$1"; shift ;;
      --update) do_update=1; shift ;;
      --help | -h) usage; exit 0 ;;
      *) usage; exit 1 ;;
    esac
  done

  local actions=0
  [ -n "$do_update" ] && actions=$((actions+1))
  [ -n "$do_global" ] && actions=$((actions+1))
  [ -n "$project" ]   && actions=$((actions+1))
  if [ "$actions" -gt 1 ]; then
    echo "error: --global, --project, and --update are mutually exclusive" >&2
    exit 1
  fi
  if [ "$actions" -eq 0 ]; then
    usage
    exit 1
  fi

  if [ -n "$do_update" ]; then update; exit 0; fi
  if [ -n "$do_global" ]; then install_global; exit 0; fi
  install_project "$project" "$mode"
}

main "$@"
