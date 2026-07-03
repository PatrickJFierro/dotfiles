#!/usr/bin/env bash
# Claude Code powerline statusline — pi-powerline-footer aesthetic
# Input: JSON via stdin

input=$(cat)

# ── Color helpers ─────────────────────────────────────────────────────────────
# Usage: c R G B TEXT
c() { printf '\033[38;2;%s;%s;%sm%s\033[0m' "$1" "$2" "$3" "$4"; }
bold() { printf '\033[1m%s\033[0m' "$1"; }

# Nerd Font icons via explicit UTF-8 hex bytes (bash 3.2 compatible)
# U+E0B1  powerline-thin-left
# U+EC19  nf-md-chip (model)
# U+F115  nf-fa-folder_open
# U+F126  nf-fa-code_fork (git branch)
# U+E70F  nf-dev-database (context)
# U+F155  nf-fa-dollar (cost)
SEP_CHAR="$(printf '\xee\x82\xb1')"
ICON_MODEL="$(printf '\xee\xb0\x99')"
ICON_FOLDER="$(printf '\xef\x84\x95')"
ICON_BRANCH="$(printf '\xef\x84\xa6')"
ICON_CONTEXT="$(printf '\xee\x9c\x8f')"
ICON_COST="$(printf '\xef\x85\x95')"

# Separator: powerline-thin, dim (#666666)
SEP="$(c 102 102 102 " ${SEP_CHAR} ")"

# ── Data extraction ───────────────────────────────────────────────────────────

model=$(printf '%s' "$input" | jq -r '.model.display_name // empty' | sed 's/Claude //')
[ -z "$model" ] && model="no-model"

cwd=$(printf '%s' "$input" | jq -r '.workspace.current_dir // .cwd // empty')
dir=$(basename "$cwd" 2>/dev/null)

used_pct=$(printf '%s' "$input" | jq -r '.context_window.used_percentage // empty')
ctx_total=$(printf '%s' "$input" | jq -r '.context_window.context_window_size // empty')
cost=$(printf '%s' "$input" | jq -r '.cost.total_cost_usd // empty')

# Effort: not in JSON schema — read from settings.json
effort=$(jq -r '.effortLevel // "medium"' ~/.claude/settings.json 2>/dev/null || echo "medium")

# ── Segments ──────────────────────────────────────────────────────────────────

seg_claude="$(c 195 124 92 "󰜡 ${model}")"

# Model segment is folded into seg_claude above
seg_model=""

# Effort: green=fast, mauve=high, gray=medium (default)
case "$effort" in
  fast)           seg_effort="$(c 181 189 104 "effort:${effort}")" ;;
  high|highest)   seg_effort="$(c 215 135 175 "effort:${effort}")" ;;
  *)              seg_effort="$(c 128 128 128 "effort:${effort}")" ;;
esac

# Path: teal (#00afaf) folder icon + basename
seg_path="$(c 0 175 175 "${ICON_FOLDER} ${dir}")"

# Git: branch + per-indicator colors; skip if not a git repo
seg_git=""
if [ -n "$cwd" ] && git -C "$cwd" rev-parse --git-dir --no-optional-locks >/dev/null 2>&1; then
  branch=$(git -C "$cwd" symbolic-ref --short HEAD 2>/dev/null \
           || git -C "$cwd" rev-parse --short HEAD 2>/dev/null)
  unstaged=$(git -C "$cwd" diff --name-only --no-optional-locks 2>/dev/null | wc -l | tr -d ' ')
  staged=$(git -C "$cwd" diff --cached --name-only --no-optional-locks 2>/dev/null | wc -l | tr -d ' ')
  untracked=$(git -C "$cwd" ls-files --others --exclude-standard --no-empty-directory 2>/dev/null | wc -l | tr -d ' ')

  if [ "$unstaged" -gt 0 ] || [ "$staged" -gt 0 ] || [ "$untracked" -gt 0 ]; then
    seg_git="$(c 255 255 0 "${ICON_BRANCH} ${branch}")"
  else
    seg_git="$(c 181 189 104 "${ICON_BRANCH} ${branch}")"
  fi
  [ "$unstaged" -gt 0 ] && seg_git="${seg_git} $(c 255 255 0 "*${unstaged}")"
  [ "$staged" -gt 0 ]   && seg_git="${seg_git} $(c 181 189 104 "+${staged}")"
  [ "$untracked" -gt 0 ] && seg_git="${seg_git} $(c 128 128 128 "?${untracked}")"
fi

# Context: database icon + threshold-colored percentage/size
seg_ctx=""
if [ -n "$used_pct" ] && [ -n "$ctx_total" ]; then
  pct=$(printf "%.1f" "$used_pct")
  if [ "$ctx_total" -ge 1000000 ]; then
    sz=$(awk "BEGIN {printf \"%.1fM\", $ctx_total/1000000}")
  else
    sz=$(awk "BEGIN {printf \"%.0fK\", $ctx_total/1000}")
  fi
  pct_int=$(printf "%.0f" "$used_pct")
  if [ "$pct_int" -gt 90 ]; then
    ctx_colored="$(c 204 102 102 "${pct}%/${sz}")"
  elif [ "$pct_int" -gt 70 ]; then
    ctx_colored="$(c 255 255 0 "${pct}%/${sz}")"
  else
    ctx_colored="$(c 102 102 102 "${pct}%/${sz}")"
  fi
  seg_ctx="${ICON_CONTEXT} ${ctx_colored}"
fi

# Cost: dollar icon + formatted cost (only after first API call)
seg_cost=""
if [ -n "$cost" ] && [ "$cost" != "0" ] && [ "$cost" != "0.0" ]; then
  cost_fmt=$(printf '$%.2f' "$cost")
  seg_cost="$(c 102 102 102 "${ICON_COST} ${cost_fmt}")"
fi

# ── Assembly ──────────────────────────────────────────────────────────────────

result="$seg_claude"
append() { [ -n "$1" ] && result="${result}${SEP}${1}"; }

append "$seg_model"
append "$seg_effort"
append "$seg_path"
append "$seg_git"
append "$seg_ctx"
append "$seg_cost"

printf '%s' "$result"
