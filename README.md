# Description
This repository stores the configuration for a lot of the tools I use regularly. Currently,
these configurations come from a mix of both Linux and MacOS systems. In the future I'd
like to make each configuration environment agnostic or segregated by intended
environment with accompanying build scripts for ease of use.

# Configured Tools/Dependencies
ZSH
- Shell

Vim/Neovim
- Text editor

Ranger
- Terminal file explorer

Tridactyl
- Vimlike keybindings for Firefox

Tmux
- Terminal multiplexer

ColorLS
- Ruby based 'ls' wrapper

Powerline
- Improved status bar for Vim/Tmux

FZF
- Fuzzy Finder

Silver Searcher
- Fast search program

# Layout

Tool configs live under `environment/` (nvim, tmux, shell, git, ghostty/iTerm,
ranger, tridactyl, fonts, bin scripts, and a global `.claude/` config). Run
`environment/install.sh` to symlink everything into place — it's idempotent,
backs up any pre-existing non-symlink files, and OS-gates macOS-only pieces
(iTerm/ghostty, `/opt/homebrew` paths) so it also loads cleanly on Linux.

`study/` and `observatory/` are personal-by-default working directories
(journal notes, in-flight mission/task context, saved queries, reports) — see
their own READMEs and § Conventions below.

# Per-project Claude workflow scaffold

`environment/link-flightdeck.sh` symlinks `<project>/.ai/{plans,research}` to
a version-controlled `flightdeck/<project>/{plans,research}` dir in this repo,
for every git repo found under `$PROJECT_ROOTS` (space-separated list, default
`$HOME`). This keeps AI planning/research notes next to the project they're
about, while actually storing them centrally here so they survive a repo
clone/delete and stay searchable across projects.

This repo's own `.ai/{plans,research}` scaffold is wired the same way by
`environment/install.sh` (into `flightdeck/<this-repo>/{plans,research}`), so
the global `~/.claude` config (symlinked from `environment/.claude/`) and this
per-project scaffold combine to give consistent Claude planning/research
storage in any project, without project-specific tooling.

Re-running `link-flightdeck.sh` is idempotent: it absorbs pre-existing files
in a project's `.ai/<kind>` dir into the flightdeck store before linking, and
never silently drops a file — name collisions get a `.conflict.<timestamp>`
suffix, unexpected non-symlink files get a `.backup.<timestamp>` rename.

# Conventions

Files under `study/`, `observatory/`, and a few other mixed dirs are
**personal by default** (gitignored) — see `.gitignore` for the exact rules.
To opt a file into version control, use one of these suffixes before its
extension:

- `*.shared.*` — meant to be shared/reviewed (e.g. `missives/design-review.shared.md`)
- `*.local.*` / `*.private.*` — explicitly personal, usable anywhere in the tree

`environment/.claude/*` uses the opposite default (ignored except for an
explicit whitelist) since `~/.claude` writes a lot of runtime-only state there
once it's symlinked in.
