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
ranger, tridactyl, fonts, bin scripts, and a global `.claude/` config).

`study/` and `observatory/` are personal-by-default working directories
(journal notes, in-flight mission/task context, saved queries, reports) — see
their own READMEs and § Conventions below.

# Install

```sh
git clone https://github.com/PatrickJFierro/dotfiles.git
cd dotfiles
./environment/install.sh
```

Re-running is safe and idempotent: existing symlinks are replaced, any
pre-existing non-symlink file at a target path is backed up to
`<path>.backup.<timestamp>` first, and steps that are already done (tpm
clone, vim-plug, the `~/.zshrc` source line, etc.) are skipped. After the
first run, open `~/.zshrc` and delete any custom lines that now live in
`environment/shell/zshrc.local` so they don't run twice, then
`source ~/.zshrc` (or restart the shell).

**macOS**: installs the iTerm dynamic profile, ghostty config, and fonts into
`~/Library/Fonts`; run `brew bundle install --file=environment/Brewfile` for
the Homebrew formulas the macOS shell branch expects (autoenv, chruby, grc,
zsh-autosuggestions, zsh-syntax-highlighting, forgit, mysql-client, etc.).

**Linux**: iTerm/ghostty/Homebrew-path steps are skipped cleanly (OS-gated on
`$OSTYPE`); fonts install to `~/.fonts` instead. The shell config falls back
to an oh-my-zsh/agnoster setup — install the equivalent packages via your
distro's package manager (oh-my-zsh, zplug, colorls, fzf, zsh-autosuggestions,
zsh-syntax-highlighting) since there's no scripted Linux package install yet.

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
