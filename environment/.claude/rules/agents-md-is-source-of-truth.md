# AGENTS.md is the source of truth; CLAUDE.md is a pointer

Project-level agent instructions live in **`AGENTS.md`** at the repo root. `AGENTS.md` is
the editor-agnostic standard (Claude Code, Cursor, Codex, Amp, and others all read it), so
it is the single source of truth for project overview, essential commands, architecture
notes, and workflow guidance.

`CLAUDE.md` must **not** duplicate that content. It is a thin pointer that redirects
Claude Code to `AGENTS.md`:

```markdown
# CLAUDE.md

See @AGENTS.md for project instructions, conventions, and workflow guidance.
```

The `@AGENTS.md` reference is an import — Claude Code inlines the referenced file, so the
real content is loaded without being copied. Keeping one copy avoids the two files drifting
apart.

## When setting up or editing a repo

- **New repo / first-time setup**: create `AGENTS.md` with the real content and make
  `CLAUDE.md` the one-line pointer above.
- **Existing repo with content in `CLAUDE.md`**: move the content verbatim into `AGENTS.md`
  (adjust only the title and the opening "this file provides guidance to Claude Code…"
  line to be agent-neutral), then replace `CLAUDE.md` with the pointer.
- **Adding project guidance later**: edit `AGENTS.md`, never `CLAUDE.md`. If you find new
  content has been added to `CLAUDE.md`, move it to `AGENTS.md` and restore the pointer.

## Don't

- Don't put project instructions in `CLAUDE.md` — they belong in `AGENTS.md`.
- Don't delete `CLAUDE.md` — keep the pointer so Claude Code still resolves the import.
- Don't let the two files hold divergent copies of the same guidance.
