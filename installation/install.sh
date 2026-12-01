#!/usr/bin/env bash
# Installs the template's agent instructions and skills into an existing repository.
# Nothing is overwritten: instruction files are appended to, other files are only
# created when missing.
#
# Usage, from anywhere inside the target repository:
#   curl -fsSL https://raw.githubusercontent.com/mochapulse/mochapulse-dramirezbe-repo-template/main/installation/install.sh | bash
#
# TEMPLATE_BASE_URL overrides the download source (for forks, branches, or local tests).

set -euo pipefail

BASE_URL="${TEMPLATE_BASE_URL:-https://raw.githubusercontent.com/mochapulse/mochapulse-dramirezbe-repo-template/main}"
INITIAL_VERSION="0.0.1"
BEGIN_MARK="<!-- BEGIN dramirezbe-template -->"
END_MARK="<!-- END dramirezbe-template -->"

SKILL_FILES=(
  ".agents/skills/dramirezbe-ODD-methodology/SKILL.md"
  ".agents/skills/dramirezbe-git-flow/SKILL.md"
  ".agents/skills/dramirezbe-stack/SKILL.md"
  ".agents/skills/dramirezbe-stack/assets/cpp/.clangd"
  ".agents/skills/dramirezbe-stack/assets/cpp/CMakeLists.txt"
  ".agents/skills/dramirezbe-stack/assets/cpp/CMakePresets.json"
  ".agents/skills/dramirezbe-stack/assets/deploy/app.service"
  ".agents/skills/dramirezbe-stack/assets/deploy/compose.yaml"
  ".agents/skills/dramirezbe-stack/assets/python/logger.py"
  ".agents/skills/dramirezbe-stack/assets/python/paths.py"
  ".agents/skills/dramirezbe-stack/assets/python/pyproject.toml"
  ".agents/skills/dramirezbe-stack/assets/python/runtime.py"
  ".agents/skills/dramirezbe-stack/assets/typescript/logger.ts"
  ".agents/skills/dramirezbe-stack/assets/typescript/paths.ts"
  ".agents/skills/dramirezbe-stack/assets/typescript/runtime.ts"
  ".agents/skills/dramirezbe-stack/assets/typescript/tsconfig.json"
  ".agents/skills/dramirezbe-stack/assets/typescript/vite.config.ts"
  ".agents/skills/dramirezbe-stack/references/cpp.md"
  ".agents/skills/dramirezbe-stack/references/deploy.md"
  ".agents/skills/dramirezbe-stack/references/python.md"
  ".agents/skills/dramirezbe-stack/references/typescript.md"
  ".agents/skills/dramirezbe-stack/references/web.md"
  ".claude/skills/dramirezbe-ODD-methodology/SKILL.md"
  ".claude/skills/dramirezbe-git-flow/SKILL.md"
  ".claude/skills/dramirezbe-stack/SKILL.md"
  ".claude/skills/dramirezbe-stack/assets/cpp/.clangd"
  ".claude/skills/dramirezbe-stack/assets/cpp/CMakeLists.txt"
  ".claude/skills/dramirezbe-stack/assets/cpp/CMakePresets.json"
  ".claude/skills/dramirezbe-stack/assets/deploy/app.service"
  ".claude/skills/dramirezbe-stack/assets/deploy/compose.yaml"
  ".claude/skills/dramirezbe-stack/assets/python/logger.py"
  ".claude/skills/dramirezbe-stack/assets/python/paths.py"
  ".claude/skills/dramirezbe-stack/assets/python/pyproject.toml"
  ".claude/skills/dramirezbe-stack/assets/python/runtime.py"
  ".claude/skills/dramirezbe-stack/assets/typescript/logger.ts"
  ".claude/skills/dramirezbe-stack/assets/typescript/paths.ts"
  ".claude/skills/dramirezbe-stack/assets/typescript/runtime.ts"
  ".claude/skills/dramirezbe-stack/assets/typescript/tsconfig.json"
  ".claude/skills/dramirezbe-stack/assets/typescript/vite.config.ts"
  ".claude/skills/dramirezbe-stack/references/cpp.md"
  ".claude/skills/dramirezbe-stack/references/deploy.md"
  ".claude/skills/dramirezbe-stack/references/python.md"
  ".claude/skills/dramirezbe-stack/references/typescript.md"
  ".claude/skills/dramirezbe-stack/references/web.md"
)
INSTRUCTION_FILES=("AGENTS.md" "CLAUDE.md")

TMP_DIR=""

log() { printf '%-9s %s\n' "$1" "$2"; }
die() { printf 'error: %s\n' "$1" >&2; exit 1; }
cleanup() { if [ -n "$TMP_DIR" ]; then rm -rf "$TMP_DIR"; fi; }

download() {
  local file="$1"
  mkdir -p "$TMP_DIR/$(dirname "$file")"
  curl -fsSL "$BASE_URL/$file" -o "$TMP_DIR/$file" || die "could not download $BASE_URL/$file"
}

create_if_missing() {
  local file="$1"
  if [ -e "$file" ] || [ -L "$file" ]; then
    log "kept" "$file (already exists)"
    return
  fi
  mkdir -p "$(dirname "$file")"
  cp "$TMP_DIR/$file" "$file"
  log "created" "$file"
}

append_block() {
  local file="$1"

  if [ -L "$file" ] && [ ! -e "$file" ]; then
    log "skipped" "$file (broken symlink)"
    return
  fi
  if [ "$file" = "CLAUDE.md" ]; then
    # A CLAUDE.md that is AGENTS.md itself must not import itself.
    if [ "$file" -ef "AGENTS.md" ]; then
      log "kept" "$file (same file as AGENTS.md)"
      return
    fi
    if [ -f "$file" ] && grep -Eq '^@(\./)?AGENTS\.md[[:space:]]*$' "$file"; then
      log "kept" "$file (already imports AGENTS.md)"
      return
    fi
  fi
  if [ -f "$file" ] && grep -qF -- "$BEGIN_MARK" "$file"; then
    log "kept" "$file (block already present)"
    return
  fi

  local action="created"
  if [ -e "$file" ]; then action="appended"; fi

  {
    if [ -s "$file" ]; then
      # Close an unterminated last line, then leave one blank line.
      if [ -n "$(tail -c 1 "$file")" ]; then printf '\n'; fi
      printf '\n'
    fi
    printf '%s\n' "$BEGIN_MARK"
    cat "$TMP_DIR/$file"
    printf '%s\n' "$END_MARK"
  } >>"$file"
  log "$action" "$file"
}

main() {
  command -v curl >/dev/null 2>&1 || die "curl is required"
  command -v git >/dev/null 2>&1 || die "git is required"

  local root
  root="$(git rev-parse --show-toplevel 2>/dev/null)" || die "run this inside a git repository"
  cd "$root"

  TMP_DIR="$(mktemp -d)"
  trap cleanup EXIT

  # Download everything first so a network failure leaves the repository untouched.
  local file
  for file in "${SKILL_FILES[@]}" "${INSTRUCTION_FILES[@]}"; do
    download "$file"
  done
  printf '%s\n' "$INITIAL_VERSION" >"$TMP_DIR/VERSION"

  printf 'Installing into %s\n' "$root"
  for file in "${SKILL_FILES[@]}"; do
    create_if_missing "$file"
  done
  for file in "${INSTRUCTION_FILES[@]}"; do
    append_block "$file"
  done

  local had_version=0
  if [ -e VERSION ] || [ -L VERSION ]; then had_version=1; fi
  create_if_missing "VERSION"
  if [ "$had_version" -eq 0 ] && [ -n "$(git tag --list 'v*')" ]; then
    log "warning" "this repository has v* tags; set VERSION to match the latest one"
  fi

  printf 'Done. Review the changes with: git status && git diff\n'
}

# Called last so a truncated download never runs a partial script.
main "$@"
