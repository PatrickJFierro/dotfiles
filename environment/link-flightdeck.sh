#!/usr/bin/env bash
# Symlink each <project-root>/<repo>/.ai/{plans,research} to the corresponding
# flightdeck/<repo>/{plans,research} dir under this dotfiles repo, so AI plans
# and research notes living next to a project repo are version-controlled here.
#
# Idempotent — re-running will:
#   - replace existing symlinks
#   - absorb any pre-existing files in the repo's .ai/<kind> dir into
#     the flightdeck dir, then remove the now-empty source dir before linking
#   - on filename collision, the incoming file is renamed
#     <stem>.conflict.<timestamp>.<ext> in the flightdeck dir so nothing is
#     lost silently
#   - any other non-symlink file at the target falls back to a
#     <path>.backup.<timestamp> rename
#
# Skips this dotfiles repo itself; its own plans link is wired by
# environment/install.sh.

set -euo pipefail

DOTFILES_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." &>/dev/null && pwd)"
FLIGHTDECK="$DOTFILES_ROOT/flightdeck"
KINDS=(plans research)
TS="$(date +%Y%m%d_%H%M%S)"

# One or more root directories to scan for git repos, space-separated.
# Override with PROJECT_ROOTS="~/work ~/oss"; defaults to $HOME.
PROJECT_ROOTS="${PROJECT_ROOTS:-$HOME}"

# ---------- pretty output -----------------------------------------------------

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_RESET=$'\033[0m'; C_BOLD=$'\033[1m'; C_DIM=$'\033[2m'
  C_RED=$'\033[31m'; C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'
  C_CYAN=$'\033[36m'
else
  C_RESET=''; C_BOLD=''; C_DIM=''
  C_RED=''; C_GREEN=''; C_YELLOW=''
  C_CYAN=''
fi

# Replace $HOME with ~ for display. The literal ~ must be escaped or bash
# tilde-expands it back to $HOME and the substitution becomes a no-op.
short() { printf '%s' "${1/#$HOME/\~}"; }

header() {
  printf '\n%s%s==>%s %s%s%s\n' "$C_BOLD" "$C_CYAN" "$C_RESET" "$C_BOLD" "$1" "$C_RESET"
}

# action <kind> <left> [right]
# kinds: link absorb conflict backup removed skip warn
action() {
  local kind="$1" left="$2" right="${3:-}"
  local color label
  case "$kind" in
    link)     color="$C_CYAN";              label="link    " ;;
    absorb)   color="$C_GREEN";             label="absorb  " ;;
    conflict) color="$C_BOLD$C_YELLOW";     label="conflict" ;;
    backup)   color="$C_YELLOW";            label="backup  " ;;
    removed)  color="$C_DIM";               label="removed " ;;
    skip)     color="$C_DIM";               label="skip    " ;;
    warn)     color="$C_BOLD$C_YELLOW";     label="WARN    " ;;
    *)        color="";                     label="$(printf '%-8s' "$kind")" ;;
  esac
  if [ -n "$right" ]; then
    printf '  %s%s%s  %s %s→%s %s\n' \
      "$color" "$label" "$C_RESET" "$(short "$left")" "$C_DIM" "$C_RESET" "$(short "$right")"
  else
    printf '  %s%s%s  %s\n' "$color" "$label" "$C_RESET" "$(short "$left")"
  fi
}

# ---------- core --------------------------------------------------------------

if [ ! -d "$FLIGHTDECK" ]; then
  printf '%sERROR:%s %s not found\n' "$C_BOLD$C_RED" "$C_RESET" "$FLIGHTDECK" >&2
  exit 1
fi

# Counters surfaced in the summary.
n_repos=0; n_skipped=0; n_links=0; n_absorbed=0; n_conflicts=0; n_backups=0

# Per-repo tally of "interesting" things, used to decide whether to expand
# the repo into a verbose section or collapse it to one compact line.
repo_events=0
repo_buffer=""

repo_log() {
  # Buffer lines instead of emitting them immediately, so we can decide at the
  # end of the repo whether to print them (verbose) or skip them (compact).
  repo_buffer+="$1"$'\n'
}

# Move every file from $src_dir into $dest_dir. Filename collisions are
# resolved by renaming the incoming file to <stem>.conflict.<timestamp>.<ext>.
absorb_dir() {
  local src_dir="$1" dest_dir="$2"
  local f name dest ext stem new_name
  while IFS= read -r -d '' f; do
    name="$(basename "$f")"
    dest="$dest_dir/$name"
    if [ -e "$dest" ]; then
      ext="${name##*.}"
      stem="${name%.*}"
      if [ "$ext" = "$name" ]; then
        new_name="$name.conflict.$TS"
      else
        new_name="$stem.conflict.$TS.$ext"
      fi
      dest="$dest_dir/$new_name"
      repo_log "$(action conflict "$f" "$dest")"
      n_conflicts=$((n_conflicts+1))
      repo_events=$((repo_events+1))
    else
      repo_log "$(action absorb "$f" "$dest")"
      n_absorbed=$((n_absorbed+1))
      repo_events=$((repo_events+1))
    fi
    mv -f "$f" "$dest"
  done < <(find "$src_dir" -mindepth 1 -maxdepth 1 -print0)
}

dir_is_empty() {
  [ -z "$(find "$1" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]
}

# Prepare the symlink target by clearing whatever is in the way.
prepare_target() {
  local target="$1" flightdeck_dir="$2"
  if [ -L "$target" ]; then
    rm -f "$target"
  elif [ -d "$target" ]; then
    if dir_is_empty "$target"; then
      rmdir "$target"
    else
      absorb_dir "$target" "$flightdeck_dir"
      rmdir "$target"
    fi
  elif [ -e "$target" ]; then
    local bak="$target.backup.$TS"
    repo_log "$(action backup "$target" "$bak")"
    n_backups=$((n_backups+1))
    repo_events=$((repo_events+1))
    mv -f "$target" "$bak"
  fi
}

link_kind() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  prepare_target "$dest" "$src"
  ln -s "$src" "$dest"
  repo_log "$(action link "$dest" "$src")"
  n_links=$((n_links+1))
}

printf '%s%s══ link-flightdeck ══════════════════════════════════════%s\n' \
  "$C_BOLD" "$C_CYAN" "$C_RESET"

# Find every git repo under each configured project root (depth <=3), skipping
# hidden dirs like ~/.tfenv that aren't actual project workspaces.
while IFS= read -r repo; do
  name="$(basename "$repo")"

  if [ "$repo" = "$DOTFILES_ROOT" ]; then
    n_skipped=$((n_skipped+1))
    continue
  fi

  n_repos=$((n_repos+1))
  repo_buffer=""
  repo_events=0

  for kind in "${KINDS[@]}"; do
    flightdeck_dir="$FLIGHTDECK/$name/$kind"
    repo_link="$repo/.ai/$kind"
    mkdir -p "$flightdeck_dir"
    link_kind "$flightdeck_dir" "$repo_link"
  done

  if [ "$repo_events" -gt 0 ]; then
    header "$name"
    printf '%s' "$repo_buffer"
  else
    # Compact: one dim line per repo when nothing notable happened.
    printf '  %s✓%s %s\n' "$C_DIM$C_GREEN" "$C_RESET" "$name"
  fi
done < <(
  for root in $PROJECT_ROOTS; do
    root="${root/#\~/$HOME}"
    find "$root" -maxdepth 3 -type d -name '.git' 2>/dev/null
  done | sed 's|/\.git$||' | grep -v '/\.' | sort -u
)

# ---------- summary -----------------------------------------------------------

printf '\n%s%s══ summary ══════════════════════════════════════════════%s\n' \
  "$C_BOLD" "$C_CYAN" "$C_RESET"
printf '  %srepos linked%s   %d\n' "$C_BOLD" "$C_RESET" "$n_repos"
printf '  %ssymlinks%s       %d\n' "$C_BOLD" "$C_RESET" "$n_links"
printf '  %sabsorbed%s       %d\n' "$C_BOLD" "$C_RESET" "$n_absorbed"
if [ "$n_conflicts" -gt 0 ]; then
  printf '  %sconflicts%s      %s%d%s\n' "$C_BOLD" "$C_RESET" "$C_BOLD$C_YELLOW" "$n_conflicts" "$C_RESET"
else
  printf '  %sconflicts%s      %d\n' "$C_BOLD" "$C_RESET" "$n_conflicts"
fi
printf '  %sbackups%s        %d\n' "$C_BOLD" "$C_RESET" "$n_backups"
if [ "$n_skipped" -gt 0 ]; then
  printf '  %sskipped%s        %d %s(dotfiles root)%s\n' "$C_BOLD" "$C_RESET" "$n_skipped" "$C_DIM" "$C_RESET"
fi
echo
