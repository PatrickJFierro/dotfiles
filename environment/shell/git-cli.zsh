# Modeled off of: https://github.com/junegunn/fzf/wiki/examples#git
#
# gitc - checkout git branch (names only, sorted by most recent commit)
function gitc() {
  local branches branch
  branches=$(git for-each-ref --sort=-committerdate refs/heads/ --format='%(refname:short)') &&
  branch=$(echo "$branches" | fzf +m --preview 'git log -20 --color=always --oneline {}') &&
  [[ -n "$branch" ]] && git checkout "$branch"
}

# gitd - safely delete a branch (refuses if not fully merged)
function gitd() {
  local branches branch
  branches=$(git for-each-ref --sort=-committerdate refs/heads/ --format='%(refname:short)') &&
  branch=$(echo "$branches" | fzf +m --preview 'git log -20 --color=always --oneline {}') &&
  [[ -n "$branch" ]] && git branch -d "$branch"
}

# gitD - force-delete a branch (discards unmerged work — use deliberately)
function gitD() {
  local branches branch
  branches=$(git for-each-ref --sort=-committerdate refs/heads/ --format='%(refname:short)') &&
  branch=$(echo "$branches" | fzf +m --preview 'git log -20 --color=always --oneline {}') &&
  [[ -n "$branch" ]] && git branch -D "$branch"
}

# _git_default_branch - resolve the repo's default branch (main or master)
# Reads origin/HEAD symbolic ref; falls back to probing refs/heads/main then master.
function _git_default_branch() {
  local b
  b=$(git symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's@^refs/remotes/origin/@@')
  if [[ -z "$b" ]]; then
    git show-ref --verify --quiet refs/heads/main && b=main
  fi
  if [[ -z "$b" ]]; then
    git show-ref --verify --quiet refs/heads/master && b=master
  fi
  echo "${b:-main}"
}

# gitre - rebase the current branch on top of an updated source branch (default: repo default branch)
function gitre() {
  local source="${1:-$(_git_default_branch)}"
  local current
  current=$(git rev-parse --abbrev-ref HEAD) || return
  if [[ "$current" == "$source" ]]; then
    echo "Already on $source; nothing to rebase." >&2
    return 1
  fi
  git checkout "$source" && \
    git pull && \
    git checkout "$current" && \
    git rebase "$source"
}

# gitrm - prune branches with no commits in the past month, refusing unmerged
function gitrm() {
  local cutoff current stale skipped branch
  cutoff=$(date -v-1m +%s 2>/dev/null || date -d '1 month ago' +%s) || return
  current=$(git rev-parse --abbrev-ref HEAD) || return
  stale=$(git for-each-ref --format='%(refname:short) %(committerdate:unix)' refs/heads/ \
    | awk -v c="$cutoff" -v cur="$current" '
        $2 < c && $1 != cur && $1 != "master" && $1 != "main" { print $1 }
      ')
  if [[ -z "$stale" ]]; then
    echo "No local branches older than 1 month."
    return 0
  fi
  echo "Local branches with no commits in the past month:"
  echo "$stale" | sed 's/^/  /'
  printf 'Delete these %d branches (safe -d; refuses unmerged)? [y/N] ' \
    "$(echo "$stale" | wc -l | tr -d ' ')"
  local reply; read -r reply
  [[ "$reply" == [yY] || "$reply" == [yY][eE][sS] ]] || { echo "Aborted."; return 1; }
  skipped=()
  echo "$stale" | while read -r branch; do
    if ! git branch -d "$branch" 2>/dev/null; then
      skipped+=("$branch")
      echo "  skipped (unmerged): $branch"
    fi
  done
  if (( ${#skipped[@]} > 0 )); then
    echo
    echo "Some branches were not deleted. Use 'gitRM' to force-delete unmerged stale branches."
  fi
}

# gitRM - force-prune stale branches (discards unmerged work after one confirmation)
function gitRM() {
  local cutoff current stale branch
  cutoff=$(date -v-1m +%s 2>/dev/null || date -d '1 month ago' +%s) || return
  current=$(git rev-parse --abbrev-ref HEAD) || return
  stale=$(git for-each-ref --format='%(refname:short) %(committerdate:unix)' refs/heads/ \
    | awk -v c="$cutoff" -v cur="$current" '
        $2 < c && $1 != cur && $1 != "master" && $1 != "main" { print $1 }
      ')
  if [[ -z "$stale" ]]; then
    echo "No local branches older than 1 month."
    return 0
  fi
  echo "Local branches with no commits in the past month:"
  echo "$stale" | sed 's/^/  /'
  printf 'Force-delete these %d branches (discards unmerged work)? [y/N] ' \
    "$(echo "$stale" | wc -l | tr -d ' ')"
  local reply; read -r reply
  [[ "$reply" == [yY] || "$reply" == [yY][eE][sS] ]] || { echo "Aborted."; return 1; }
  echo "$stale" | while read -r branch; do
    git branch -D "$branch"
  done
}

# gitcr - checkout git branch (including remote branches)
function gitcr() {
  local branches branch
  branches=$(git branch --all | grep -v HEAD) &&
  branch=$(echo "$branches" |
           fzf-tmux -d $(( 2 + $(wc -l <<< "$branches") )) +m --preview 'git log -20 --color=always --oneline {}') &&
  git checkout $(echo "$branch" | sed "s/.* //" | sed "s#remotes/[^/]*/##")
}

# gitc - checkout git branch (including remote branches), sorted by most recent commit, limit 30 last branches
function gitcl() {
  local branches branch
  branches=$(git for-each-ref --count=30 --sort=-committerdate refs/heads/ --format="%(refname:short)") &&
  branch=$(echo "$branches" |
           fzf-tmux -d $(( 2 + $(wc -l <<< "$branches") )) +m --preview 'git log -20 --color=always --oneline {}') &&
  git checkout $(echo "$branch" | sed "s/.* //" | sed "s#remotes/[^/]*/##")
}

# fco - checkout git branch/tag
function fco() {
  local tags branches target
  branches=$(
    git --no-pager branch --all \
      --format="%(if)%(HEAD)%(then)%(else)%(if:equals=HEAD)%(refname:strip=3)%(then)%(else)%1B[0;34;1mbranch%09%1B[m%(refname:short)%(end)%(end)" \
    | sed '/^$/d') || return
  tags=$(
    git --no-pager tag | awk '{print "\x1b[35;1mtag\x1b[m\t" $1}') || return
  target=$(
    (echo "$branches"; echo "$tags") |
    fzf --no-hscroll --no-multi -n 2 \
        --ansi) || return
  git checkout $(awk '{print $2}' <<<"$target" )
}


# fco_preview - checkout git branch/tag, with a preview showing the commits between the tag/branch and HEAD
function fco_preview() {
  local tags branches target
  branches=$(
    git --no-pager branch --all \
      --format="%(if)%(HEAD)%(then)%(else)%(if:equals=HEAD)%(refname:strip=3)%(then)%(else)%1B[0;34;1mbranch%09%1B[m%(refname:short)%(end)%(end)" \
    | sed '/^$/d') || return
  tags=$(
    git --no-pager tag | awk '{print "\x1b[35;1mtag\x1b[m\t" $1}') || return
  target=$(
    (echo "$branches"; echo "$tags") |
    fzf --no-hscroll --no-multi -n 2 \
        --ansi --preview="git --no-pager log -150 --pretty=format:%s '..{2}'") || return
  git checkout $(awk '{print $2}' <<<"$target" )
}
