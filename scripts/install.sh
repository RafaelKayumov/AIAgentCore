#!/usr/bin/env bash
#
# ai-agent-core installer.
#   --global           compile + symlink global entry points
#   --project <path>   inject core-rules + memory-bank templates into <path>/.ai/
#   --update           git pull --rebase + recompile + refresh global symlinks
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
COMPILE_PY="$REPO_ROOT/scripts/compile_rules.py"
TARGETS_DIR="$REPO_ROOT/agent-targets"

usage() {
  cat <<'EOF'
Usage: ./scripts/install.sh [OPTIONS]

Options:
  --global             Compile + symlink global entry points (CLAUDE.md, AGENTS.md)
  --project <path>     Inject core-rules/ and memory-bank-templates/ into <path>/.ai/
                       and initialize <path>/.ai/state/ (no overwrite of existing files)
  --update             git pull --rebase, recompile, refresh global symlinks
  --help, -h           Show this message

Examples:
  ./scripts/install.sh --global
  ./scripts/install.sh --project /path/to/my-app
  ./scripts/install.sh --update
EOF
}

compile() {
  echo "==> Compiling agent-targets/ from core-rules/"
  python3 "$COMPILE_PY"
}

# Copy all files under $1 into $2, never overwriting an existing destination file.
copy_dir_no_clobber() {
  local src="$1" dst="$2"
  mkdir -p "$dst"
  local file rel dest
  while IFS= read -r -d '' file; do
    rel="${file#"$src"/}"
    dest="$dst/$rel"
    if [ -e "$dest" ]; then
      continue
    fi
    mkdir -p "$(dirname "$dest")"
    cp "$file" "$dest"
  done < <(find "$src" -type f -print0)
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
  link_file "$TARGETS_DIR/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
  link_file "$TARGETS_DIR/AGENTS.md" "$HOME/.config/opencode/AGENTS.md"
  echo
  echo "==> Cursor / Windsurf global setup (copy-paste):"
  echo "  Cursor:  Settings → Rules → User Rules → paste contents of:"
  echo "           $TARGETS_DIR/.cursorrules"
  echo "  Windsurf: create ~/.codeium/windsurf/memories/global_rules.md from:"
  echo "           $TARGETS_DIR/.windsurfrules"
}

install_global() {
  compile
  link_global
}

install_project() {
  local path="$1"
  if [ ! -d "$path" ]; then
    echo "error: project path not found: $path" >&2
    exit 1
  fi
  local ai_core="$path/.ai/core"
  local ai_state="$path/.ai/state"
  echo "==> Injecting core rules into $ai_core"
  copy_dir_no_clobber "$REPO_ROOT/core-rules" "$ai_core/core-rules"
  copy_dir_no_clobber "$REPO_ROOT/orchestration/memory-bank-templates" "$ai_core/memory-bank-templates"
  echo "==> Initializing memory bank at $ai_state (no overwrite)"
  local f
  for f in PROJECT_CONTEXT.md DECISIONS.md ACTIVE_PLAN.md HANDOFF_LOG.md; do
    if [ ! -e "$ai_state/$f" ]; then
      cp "$REPO_ROOT/orchestration/memory-bank-templates/$f" "$ai_state/$f"
      echo "    created: $ai_state/$f"
    else
      echo "    kept:    $ai_state/$f"
    fi
  done
  echo
  echo "==> Done. Add these lines to the project's .gitignore:"
  echo "    .ai/state/ACTIVE_PLAN.md"
  echo "    .ai/state/HANDOFF_LOG.md"
}

update() {
  echo "==> Pulling latest (git pull --rebase)"
  git -C "$REPO_ROOT" pull --rebase
  compile
  link_global
}

main() {
  if [ $# -eq 0 ]; then
    usage
    exit 1
  fi
  case "${1:-}" in
    --global)
      install_global
      ;;
    --project)
      shift
      if [ $# -lt 1 ]; then
        usage
        exit 1
      fi
      install_project "$1"
      ;;
    --update)
      update
      ;;
    --help | -h)
      usage
      ;;
    *)
      usage
      exit 1
      ;;
  esac
}

main "$@"
