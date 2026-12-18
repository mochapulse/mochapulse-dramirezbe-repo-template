#!/usr/bin/env bash
# Installs or updates the template's agent instructions, skills and subagent roles in an
# existing git repository. Safe to run again: unchanged files are reported as "kept".
#
# - Template files (the drbe-* skills and the drbe-agents-* roles) are created when
#   missing and updated when they differ. The previous version is kept next to it as
#   <file>.bak-<timestamp>, so local edits are never lost.
# - Shared files (AGENTS.md, CLAUDE.md, .gitignore) are never replaced. The template content goes
#   in a marked block: appended the first time, refreshed in place on later runs. Everything
#   outside the block is left untouched.
# - VERSION is created only when missing.
# - Installs made under the old "dramirezbe" names are migrated: old files are renamed to
#   <file>.bak-<timestamp> and the old block markers are renamed.
#
# By default it installs the latest published release, using that release's own installer.
#
# Usage, from anywhere inside the target repository:
#   curl -fsSL https://raw.githubusercontent.com/mochapulse/mochapulse-dramirezbe-repo-template/main/installation/install.sh | bash
#
# TEMPLATE_BASE_URL overrides the download source (for a specific tag or branch, forks, or local
# tests), for example .../mochapulse-dramirezbe-repo-template/<ref> or file:///path/to/template.

set -euo pipefail

REPO="mochapulse/mochapulse-dramirezbe-repo-template"
BASE_URL="${TEMPLATE_BASE_URL:-}"
INITIAL_VERSION="0.0.1"
STAMP="$(date +%Y%m%d-%H%M%S)"

TEMPLATE_FILES=(
  ".claude/agents/.gitkeep"
  ".agents/roles/drbe-agents-explorer.md"
  ".agents/roles/drbe-agents-implementer.md"
  ".agents/roles/drbe-agents-reviewer.md"
  ".agents/skills/drbe-agents-orchestrator/SKILL.md"
  ".agents/skills/drbe-agents-orchestrator/references/claude-code.md"
  ".agents/skills/drbe-agents-orchestrator/references/codex.md"
  ".agents/skills/drbe-agents-orchestrator/references/opencode.md"
  ".agents/skills/drbe-agents-orchestrator/references/pi.md"
  ".claude/skills/drbe-agents-orchestrator/SKILL.md"
  ".claude/skills/drbe-agents-orchestrator/references/claude-code.md"
  ".claude/skills/drbe-agents-orchestrator/references/codex.md"
  ".claude/skills/drbe-agents-orchestrator/references/opencode.md"
  ".claude/skills/drbe-agents-orchestrator/references/pi.md"
  ".agents/skills/drbe-ODD-methodology/SKILL.md"
  ".agents/skills/drbe-git-flow/SKILL.md"
  ".agents/skills/drbe-stack/SKILL.md"
  ".agents/skills/drbe-stack/assets/cpp/.clangd"
  ".agents/skills/drbe-stack/assets/cpp/CMakeLists.txt"
  ".agents/skills/drbe-stack/assets/cpp/CMakePresets.json"
  ".agents/skills/drbe-stack/assets/deploy/app.service"
  ".agents/skills/drbe-stack/assets/deploy/compose.yaml"
  ".agents/skills/drbe-stack/assets/python/logger.py"
  ".agents/skills/drbe-stack/assets/python/paths.py"
  ".agents/skills/drbe-stack/assets/python/pyproject.toml"
  ".agents/skills/drbe-stack/assets/python/runtime.py"
  ".agents/skills/drbe-stack/assets/rust/Cargo.toml"
  ".agents/skills/drbe-stack/assets/rust/build.rs"
  ".agents/skills/drbe-stack/assets/rust/config/logger.rs"
  ".agents/skills/drbe-stack/assets/rust/config/mod.rs"
  ".agents/skills/drbe-stack/assets/rust/config/paths.rs"
  ".agents/skills/drbe-stack/assets/rust/config/runtime.rs"
  ".agents/skills/drbe-stack/assets/rust/main.rs"
  ".agents/skills/drbe-stack/assets/rust/rustfmt.toml"
  ".agents/skills/drbe-stack/assets/rust/shared/mod.rs"
  ".agents/skills/drbe-stack/assets/typescript/logger.ts"
  ".agents/skills/drbe-stack/assets/typescript/paths.ts"
  ".agents/skills/drbe-stack/assets/typescript/runtime.ts"
  ".agents/skills/drbe-stack/assets/typescript/tsconfig.json"
  ".agents/skills/drbe-stack/assets/typescript/vite.config.ts"
  ".agents/skills/drbe-stack/references/cpp.md"
  ".agents/skills/drbe-stack/references/deploy.md"
  ".agents/skills/drbe-stack/references/python.md"
  ".agents/skills/drbe-stack/references/rust.md"
  ".agents/skills/drbe-stack/references/typescript.md"
  ".agents/skills/drbe-stack/references/web.md"
  ".claude/skills/drbe-ODD-methodology/SKILL.md"
  ".claude/skills/drbe-git-flow/SKILL.md"
  ".claude/skills/drbe-stack/SKILL.md"
  ".claude/skills/drbe-stack/assets/cpp/.clangd"
  ".claude/skills/drbe-stack/assets/cpp/CMakeLists.txt"
  ".claude/skills/drbe-stack/assets/cpp/CMakePresets.json"
  ".claude/skills/drbe-stack/assets/deploy/app.service"
  ".claude/skills/drbe-stack/assets/deploy/compose.yaml"
  ".claude/skills/drbe-stack/assets/python/logger.py"
  ".claude/skills/drbe-stack/assets/python/paths.py"
  ".claude/skills/drbe-stack/assets/python/pyproject.toml"
  ".claude/skills/drbe-stack/assets/python/runtime.py"
  ".claude/skills/drbe-stack/assets/rust/Cargo.toml"
  ".claude/skills/drbe-stack/assets/rust/build.rs"
  ".claude/skills/drbe-stack/assets/rust/config/logger.rs"
  ".claude/skills/drbe-stack/assets/rust/config/mod.rs"
  ".claude/skills/drbe-stack/assets/rust/config/paths.rs"
  ".claude/skills/drbe-stack/assets/rust/config/runtime.rs"
  ".claude/skills/drbe-stack/assets/rust/main.rs"
  ".claude/skills/drbe-stack/assets/rust/rustfmt.toml"
  ".claude/skills/drbe-stack/assets/rust/shared/mod.rs"
  ".claude/skills/drbe-stack/assets/typescript/logger.ts"
  ".claude/skills/drbe-stack/assets/typescript/paths.ts"
  ".claude/skills/drbe-stack/assets/typescript/runtime.ts"
  ".claude/skills/drbe-stack/assets/typescript/tsconfig.json"
  ".claude/skills/drbe-stack/assets/typescript/vite.config.ts"
  ".claude/skills/drbe-stack/references/cpp.md"
  ".claude/skills/drbe-stack/references/deploy.md"
  ".claude/skills/drbe-stack/references/python.md"
  ".claude/skills/drbe-stack/references/rust.md"
  ".claude/skills/drbe-stack/references/typescript.md"
  ".claude/skills/drbe-stack/references/web.md"
)

# Shared files: "<target>|<source in the template>|<comment style>".
BLOCK_FILES=(
  "AGENTS.md|AGENTS.md|html"
  "CLAUDE.md|CLAUDE.md|html"
  ".gitignore|installation/gitignore.block|hash"
)

TMP_DIR=""

log() { printf '%-9s %s\n' "$1" "$2"; }
die() { printf 'error: %s\n' "$1" >&2; exit 1; }
cleanup() { if [ -n "$TMP_DIR" ]; then rm -rf "$TMP_DIR"; fi; }

download() {
  local file="$1"
  mkdir -p "$TMP_DIR/$(dirname "$file")"
  curl -fsSL "$BASE_URL/$file" -o "$TMP_DIR/$file" || die "could not download $BASE_URL/$file"
}

begin_mark() { if [ "$1" = "hash" ]; then echo "# BEGIN drbe-template"; else echo "<!-- BEGIN drbe-template -->"; fi; }
end_mark() { if [ "$1" = "hash" ]; then echo "# END drbe-template"; else echo "<!-- END drbe-template -->"; fi; }

# Runs the installer of the latest release, so its file list always matches the files it downloads.
install_latest_release() {
  local url tag base
  # GitHub redirects /releases/latest to /releases/tag/<tag>; no API token or rate limit involved.
  url="$(curl -fsSL -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest")" ||
    die "could not look up the latest release of $REPO"
  case "$url" in
    */releases/tag/*) tag="${url##*/}" ;;
    *) die "$REPO has no published release" ;;
  esac
  base="https://raw.githubusercontent.com/$REPO/$tag"
  curl -fsSL "$base/installation/install.sh" -o "$TMP_DIR/install.sh" ||
    die "could not download the installer of release $tag"
  printf 'Using release %s\n' "$tag"
  TEMPLATE_BASE_URL="$base" bash "$TMP_DIR/install.sh"
}

# The template used to be named "dramirezbe". Retire those files so agents do not load every skill
# twice, and rename the block markers so the blocks are refreshed instead of appended again.
migrate_legacy_names() {
  local file old entry target source style
  for file in "${TEMPLATE_FILES[@]}"; do
    old="${file//drbe-/dramirezbe-}"
    if [ "$old" != "$file" ] && [ -f "$old" ] && [ ! -L "$old" ]; then
      mv "$old" "$old.bak-$STAMP"
      log "retired" "$old (renamed to $old.bak-$STAMP)"
    fi
  done
  # Subagent files generated per session under the old names.
  for old in .claude/agents/dramirezbe-agents-*.md .codex/agents/dramirezbe-agents-*.toml \
    .opencode/agents/dramirezbe-agents-*.md .pi/agents/dramirezbe-agents-*.md; do
    if [ -f "$old" ] && [ ! -L "$old" ]; then
      mv "$old" "$old.bak-$STAMP"
      log "retired" "$old (renamed to $old.bak-$STAMP)"
    fi
  done
  for entry in "${BLOCK_FILES[@]}"; do
    IFS='|' read -r target source style <<<"$entry"
    if [ -f "$target" ] && grep -q 'dramirezbe-template' "$target"; then
      sed -E 's/^(# |<!-- )(BEGIN|END) dramirezbe-template( -->)?$/\1\2 drbe-template\3/' \
        "$target" >"$TMP_DIR/markers.out"
      if ! cmp -s "$TMP_DIR/markers.out" "$target"; then
        cat "$TMP_DIR/markers.out" >"$target"
        log "migrated" "$target (block markers renamed)"
      fi
    fi
  done
}

# Template-owned file: create, keep if identical, or update with a backup.
install_template_file() {
  local file="$1" src="$TMP_DIR/$1"
  if [ -L "$file" ]; then
    log "skipped" "$file (symlink; update its target by hand)"
    return
  fi
  if [ ! -e "$file" ]; then
    mkdir -p "$(dirname "$file")"
    cp "$src" "$file"
    log "created" "$file"
  elif cmp -s "$src" "$file"; then
    log "kept" "$file (up to date)"
  else
    cp "$file" "$file.bak-$STAMP"
    cp "$src" "$file"
    log "updated" "$file (previous version: $file.bak-$STAMP)"
  fi
}

# Shared file: append the marked block, or refresh it in place.
install_block() {
  local file="$1" src="$TMP_DIR/$2" style="$3"
  local begin end
  begin="$(begin_mark "$style")"
  end="$(end_mark "$style")"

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

  if [ -f "$file" ] && grep -qxF -- "$begin" "$file"; then
    local nb ne
    nb="$(grep -cxF -- "$begin" "$file" || true)"
    ne="$(grep -cxF -- "$end" "$file" || true)"
    if [ "$nb" -ne 1 ] || [ "$ne" -ne 1 ] ||
       [ "$(grep -nxF -- "$begin" "$file" | cut -d: -f1)" -gt "$(grep -nxF -- "$end" "$file" | cut -d: -f1)" ]; then
      log "skipped" "$file (template markers are damaged; fix them by hand)"
      return
    fi
    awk -v b="$begin" -v e="$end" -v src="$src" '
      $0 == b { print; while ((getline line < src) > 0) print line; skip = 1; next }
      $0 == e { skip = 0; print; next }
      !skip   { print }
    ' "$file" >"$TMP_DIR/block.out"
    if cmp -s "$TMP_DIR/block.out" "$file"; then
      log "kept" "$file (block up to date)"
    else
      cat "$TMP_DIR/block.out" >"$file"
      log "updated" "$file (template block refreshed)"
    fi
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
    printf '%s\n' "$begin"
    cat "$src"
    printf '%s\n' "$end"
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

  if [ -z "$BASE_URL" ]; then
    install_latest_release
    return
  fi

  # Download everything first so a network failure leaves the repository untouched.
  local file entry target source style
  for file in "${TEMPLATE_FILES[@]}"; do
    download "$file"
  done
  for entry in "${BLOCK_FILES[@]}"; do
    IFS='|' read -r target source style <<<"$entry"
    download "$source"
  done

  printf 'Installing into %s\n' "$root"
  migrate_legacy_names
  for file in "${TEMPLATE_FILES[@]}"; do
    install_template_file "$file"
  done
  for entry in "${BLOCK_FILES[@]}"; do
    IFS='|' read -r target source style <<<"$entry"
    install_block "$target" "$source" "$style"
  done

  if [ -e VERSION ] || [ -L VERSION ]; then
    log "kept" "VERSION (already exists)"
  else
    printf '%s\n' "$INITIAL_VERSION" >VERSION
    log "created" "VERSION"
    if [ -n "$(git tag --list 'v*')" ]; then
      log "warning" "this repository has v* tags; set VERSION to match the latest one"
    fi
  fi

  printf 'Done. Review the changes with: git status && git diff\n'
}

# Called last so a truncated download never runs a partial script.
main "$@"
