#!/usr/bin/env bash
# Install dotfiles from environment/ into $HOME via symlinks.
#
# Idempotent — re-running will:
#   - back up any non-symlink file at the target path to <path>.backup.<timestamp>
#   - replace existing symlinks
#   - skip the .claude move if already done
#   - skip the ~/.zshrc source-line append if already present
#
# Does NOT strip old custom lines from ~/.zshrc. After running this, manually
# delete lines that are now duplicated in shell/zshrc.local (e.g. leftover
# oh-my-zsh/prompt/alias setup from a previous config). See README.md.

set -euo pipefail

ENV_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
TS="$(date +%Y%m%d_%H%M%S)"

# ---------- pretty output -----------------------------------------------------

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_RESET=$'\033[0m'; C_BOLD=$'\033[1m'; C_DIM=$'\033[2m'
  C_YELLOW=$'\033[33m'; C_BLUE=$'\033[34m'; C_CYAN=$'\033[36m'
else
  C_RESET='' C_BOLD='' C_DIM='' C_YELLOW='' C_BLUE='' C_CYAN=''
fi

# Replace $HOME with ~ for display. The literal ~ must be escaped or bash
# tilde-expands it back to $HOME and the substitution becomes a no-op.
short() { printf '%s' "${1/#$HOME/\~}"; }

header() {
  printf '\n%s%s==>%s %s%s%s\n' "$C_BOLD" "$C_CYAN" "$C_RESET" "$C_BOLD" "$1" "$C_RESET"
}

# action <kind> <left> [right]
# kinds: link copy backup skip warn
action() {
  local kind="$1" left="$2" right="${3:-}"
  local color label
  case "$kind" in
    link)   color="$C_CYAN";          label="link    " ;;
    copy)   color="$C_BLUE";          label="copy    " ;;
    backup) color="$C_YELLOW";        label="backup  " ;;
    skip)   color="$C_DIM";           label="skip    " ;;
    note)   color="$C_DIM";           label="note    " ;;
    warn)   color="$C_BOLD$C_YELLOW"; label="WARN    " ;;
    *)      color="";                 label="$(printf '%-8s' "$kind")" ;;
  esac
  if [ -n "$right" ]; then
    printf '  %s%s%s  %s %s→%s %s\n' \
      "$color" "$label" "$C_RESET" "$(short "$left")" "$C_DIM" "$C_RESET" "$(short "$right")"
  else
    printf '  %s%s%s  %s\n' "$color" "$label" "$C_RESET" "$(short "$left")"
  fi
}

# ---------- counters ----------------------------------------------------------

n_links=0; n_copies=0; n_backups=0; n_skipped=0

backup_if_exists() {
  local target="$1"
  if [ -L "$target" ]; then
    rm "$target"
  elif [ -e "$target" ]; then
    local bak="$target.backup.$TS"
    action backup "$target" "$bak"
    n_backups=$((n_backups+1))
    mv "$target" "$bak"
  fi
}

link() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  backup_if_exists "$dest"
  ln -s "$src" "$dest"
  action link "$dest" "$src"
  n_links=$((n_links+1))
}

copy() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  backup_if_exists "$dest"
  cp "$src" "$dest"
  action copy "$dest" "$src"
  n_copies=$((n_copies+1))
}

# ---------- core --------------------------------------------------------------

printf '%s%s══ install dotfiles ═════════════════════════════════════%s\n' \
  "$C_BOLD" "$C_CYAN" "$C_RESET"

header "shell/p10k.zsh"
link "$ENV_DIR/shell/p10k.zsh" "$HOME/.p10k.zsh"

header "tmux"
link "$ENV_DIR/tmux/tmux.conf" "$HOME/.tmux.conf"

header "tmux plugin manager (tpm)"
TPM_DIR="$HOME/.tmux/plugins/tpm"
if [ -d "$TPM_DIR/.git" ]; then
  action skip "tpm already installed"
  n_skipped=$((n_skipped+1))
elif [ -e "$TPM_DIR" ]; then
  action warn "$TPM_DIR exists but is not a git checkout — skipping clone"
else
  if git clone --quiet https://github.com/tmux-plugins/tpm "$TPM_DIR" 2>/dev/null; then
    action note "cloned tpm to $TPM_DIR"
  else
    action warn "failed to clone tpm (no network?) — install manually"
  fi
fi

if [[ "$OSTYPE" == darwin* ]]; then
  header "iTerm dynamic profile"
  # iTerm auto-loads any JSON file dropped here; format is {"Profiles":[<profile-obj>]}.
  link "$ENV_DIR/iterm/profile.json" "$HOME/Library/Application Support/iTerm2/DynamicProfiles/profile.json"

  header "ghostty"
  # Ghostty auto-reads this XDG path on macOS. Replicates the iTerm profile above.
  link "$ENV_DIR/ghostty/config" "$HOME/.config/ghostty/config"
else
  header "iTerm / ghostty"
  action skip "macOS-only terminal configs — skipping on $OSTYPE"
  n_skipped=$((n_skipped+1))
fi

header "git config"
# Symlinked to the XDG path git auto-reads. Git merges it UNDER ~/.gitconfig and
# its includes, so it only layers settings unset elsewhere (branch colors, delta
# pager) — no include-path edit needed.
link "$ENV_DIR/git/config" "$HOME/.config/git/config"

header "nvim"
link "$ENV_DIR/nvim/init.vim" "$HOME/.config/nvim/init.vim"
# Persistent undo dir referenced by `set undodir=` in init.vim. nvim will not
# create it itself — missing → silent failure to write undo history.
NVIM_UNDO_DIR="$HOME/.local/state/nvim/undo"
if [ -d "$NVIM_UNDO_DIR" ]; then
  action skip "$NVIM_UNDO_DIR already exists"
  n_skipped=$((n_skipped+1))
else
  mkdir -p "$NVIM_UNDO_DIR"
  action note "created $NVIM_UNDO_DIR"
fi

header "vim-plug"
PLUG_FILE="$HOME/.vim/autoload/plug.vim"
if [ -f "$PLUG_FILE" ]; then
  action skip "vim-plug already installed"
  n_skipped=$((n_skipped+1))
else
  if curl -fsLo "$PLUG_FILE" --create-dirs \
       https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim 2>/dev/null; then
    action note "installed vim-plug to $PLUG_FILE"
    action note "run :PlugInstall in nvim to fetch plugins"
  else
    action warn "failed to fetch vim-plug — install manually"
  fi
fi

header "ranger"
link "$ENV_DIR/ranger" "$HOME/.config/ranger"

header "tridactyl"
link "$ENV_DIR/tridactyl/tridactylrc" "$HOME/.config/tridactyl/tridactylrc"

header "fonts"
if [[ "$OSTYPE" == darwin* ]]; then
  FONTS_DEST="$HOME/Library/Fonts"
else
  FONTS_DEST="$HOME/.fonts"
fi
for f in "$ENV_DIR"/fonts/*; do
  [ -e "$f" ] || continue
  link "$f" "$FONTS_DEST/$(basename "$f")"
done

header "bin scripts"
mkdir -p "$HOME/bin"
for script in vim tmuxde tmuxde-reset preflight-shellcheck claude-direct tmux-claude-flag tmux-claude-install tmux-claude-hook tmux-claude-summary tmux-claude-doctor; do
  link "$ENV_DIR/bin/$script" "$HOME/bin/$script"
done

header "brew prereqs"
if command -v brew >/dev/null 2>&1; then
  if brew bundle check --file="$ENV_DIR/Brewfile" >/dev/null 2>&1; then
    action note "all formulas installed"
  else
    action warn "missing brew formulas — run: brew bundle install --file=$ENV_DIR/Brewfile"
  fi
else
  action warn "brew not found on PATH — skipping prereq check (Linux: install equivalents via your distro's package manager)"
fi

header ".claude"
NEW_CLAUDE="$ENV_DIR/.claude"
if [ -d "$NEW_CLAUDE" ]; then
  link "$NEW_CLAUDE" "$HOME/.claude"
else
  action warn "$NEW_CLAUDE not present — skipping ~/.claude link"
fi

DOTFILES_ROOT="$(cd "$ENV_DIR/.." && pwd)"
DOTFILES_NAME="$(basename "$DOTFILES_ROOT")"

# link_own_ai_path <name>: ensure .ai/<name> (in this repo) is a symlink to
# flightdeck/<this-repo>/<name>. Creates the target dir if missing. If the
# link path is a non-empty real dir, warns instead of clobbering — user must
# move the contents manually and re-run. Mirrors link-flightdeck.sh's per-repo
# wiring, but for this repo itself (which link-flightdeck.sh skips).
link_own_ai_path() {
  local name="$1"
  local target="$DOTFILES_ROOT/flightdeck/$DOTFILES_NAME/$name"
  local link="$DOTFILES_ROOT/.ai/$name"
  local relative="../flightdeck/$DOTFILES_NAME/$name"

  header ".ai/$name → flightdeck/$DOTFILES_NAME/$name"
  mkdir -p "$target"
  mkdir -p "$(dirname "$link")"
  if [ -L "$link" ]; then
    action skip "already linked"
    n_skipped=$((n_skipped+1))
  elif [ -d "$link" ] && [ -z "$(find "$link" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]; then
    rmdir "$link"
    ln -s "$relative" "$link"
    action link "$link" "$relative"
    n_links=$((n_links+1))
  elif [ -d "$link" ]; then
    action warn "$link is a non-empty directory; not converting to symlink"
    action note "manually move its contents to $target, then re-run"
  else
    ln -s "$relative" "$link"
    action link "$link" "$relative"
    n_links=$((n_links+1))
  fi
}

link_own_ai_path plans
link_own_ai_path research

header "source zshrc.local from ~/.zshrc"
ZSHRC_LOCAL="$ENV_DIR/shell/zshrc.local"
if grep -Fq "$ZSHRC_LOCAL" "$HOME/.zshrc" 2>/dev/null; then
  action skip "already sourced"
  n_skipped=$((n_skipped+1))
else
  {
    echo ""
    echo "# dotfiles/environment — custom shell config"
    echo "[ -f \"$ZSHRC_LOCAL\" ] && source \"$ZSHRC_LOCAL\""
  } >> "$HOME/.zshrc"
  action note "appended source line to ~/.zshrc"
fi

header "prune stale .claude backups"
PRUNE_COUNT=0
for f in "$ENV_DIR/.claude/"settings.json.backup-* "$HOME/.claude/"settings.json.backup-*; do
  [ -e "$f" ] || continue
  # macOS find: -mtime +30 matches files older than 30 days
  if find "$f" -mtime +30 -print -quit 2>/dev/null | grep -q .; then
    rm -f "$f"
    action note "pruned $(short "$f")"
    PRUNE_COUNT=$((PRUNE_COUNT+1))
  fi
done
[ "$PRUNE_COUNT" -eq 0 ] && { action skip "no stale backups"; n_skipped=$((n_skipped+1)); }

# ---------- summary -----------------------------------------------------------

printf '\n%s%s══ summary ══════════════════════════════════════════════%s\n' \
  "$C_BOLD" "$C_CYAN" "$C_RESET"
printf '  %ssymlinks%s   %d\n' "$C_BOLD" "$C_RESET" "$n_links"
printf '  %scopies%s     %d\n' "$C_BOLD" "$C_RESET" "$n_copies"
printf '  %sbackups%s    %d\n' "$C_BOLD" "$C_RESET" "$n_backups"
if [ "$n_skipped" -gt 0 ]; then
  printf '  %sskipped%s    %d\n' "$C_BOLD" "$C_RESET" "$n_skipped"
fi

printf '\n%sNEXT STEP%s — open ~/.zshrc and delete any custom lines that now live in\n' "$C_BOLD$C_YELLOW" "$C_RESET"
printf '  shell/zshrc.local (e.g. leftover oh-my-zsh/prompt/alias setup from a\n'
printf '  previous config). Otherwise they run twice.\n'
printf '  Then: %ssource ~/.zshrc%s (or restart the shell).\n\n' "$C_BOLD" "$C_RESET"
