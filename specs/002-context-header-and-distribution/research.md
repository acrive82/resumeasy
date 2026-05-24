# Phase 0 Research: Context Header & Distribution (v0.2)

All unknowns were resolved empirically during this feature's investigation. Sources: direct
inspection of a real transcript file, the official Claude Code plugin-marketplace docs, and a local
tooling check.

## Decision 1: Source the last prompt from the transcript's `last-prompt` entry

- **Decision**: Read the most recent `{"type":"last-prompt", ...}` line from the file at
  `transcript_path` and use its `lastPrompt` string.
- **Rationale**: Verified by inspecting a real transcript JSONL: there is a dedicated entry
  `{"type":"last-prompt","lastPrompt":"<user text>","leafUuid":...,"sessionId":...}`. This is far
  cleaner than scanning `type:"user"` entries, many of which are tool results, not typed prompts.
- **Alternatives considered**: Parsing `user` message entries (rejected: noisy, mixes tool results);
  asking Claude Code for the prompt (no such hook field — SessionEnd payload has only
  `session_id`/`cwd`/`transcript_path`/`reason`).

## Decision 2: Last-prompt snippet prefers `jq`, omitted without it

- **Decision**: Extract `lastPrompt` with `jq` when available; if `jq` is absent or extraction fails
  or yields empty, omit the prompt line entirely.
- **Rationale**: Robust JSONL parsing without `jq` is fragile; the constitution forbids *hard* runtime
  dependencies. Best-effort-with-`jq` keeps the core flow dependency-free (Principle I) while giving the
  nicety where `jq` exists. The other two header fields (timestamp, branch) need no `jq`.
- **Alternatives considered**: POSIX grep/sed JSON parsing (rejected: brittle on escaped quotes/unicode);
  bundling a parser (rejected: over-engineering).

## Decision 3: Build the generated script with `printf` (dynamic) + quoted heredoc (static)

- **Decision**: Emit `#!`, comments, and dynamic header lines via `printf '<fmt>' "$value"`; emit the
  `session_id='...'` line via `printf`; emit the static resume/self-delete body via a `<<'BODY'`
  quoted heredoc.
- **Rationale**: Free-text header values (prompt, branch) must never be evaluated. With an *unquoted*
  heredoc, `$(...)`/backticks in the text would execute. Passing values as `printf` arguments means the
  shell never re-parses them — safe by construction (FR-006, Principle IV). The quoted heredoc keeps
  `$session_id`, `$0`, `$?` literal in the output.
- **Alternatives considered**: Keep the single unquoted heredoc and escape free text (rejected: easy to
  get wrong, injection-prone); generate via a templating tool (rejected: dependency + complexity).

## Decision 4: Sanitise the snippet to one truncated line

- **Decision**: Collapse CR/LF/TAB to spaces and truncate to ~100 chars before emitting the prompt line.
- **Rationale**: FR-005 — the header must stay one readable line and never distort the script. printf
  args are already injection-safe, so this is purely cosmetic/robustness.

## Decision 5: Distribution via `.claude-plugin/marketplace.json`

- **Decision**: Add `.claude-plugin/marketplace.json` alongside `plugin.json`, with a plugin entry
  whose `source` is `"./"` (plugin lives at the repo root). Install path:
  `claude plugin marketplace add acrive82/resumeasy` → `claude plugin install resumeasy@resumeasy`.
- **Rationale**: Confirmed against the marketplace docs: marketplace name = top-level `name`; install is
  `<plugin-name>@<marketplace-name>`; `source: "./"` means "plugin is this repo root". When installed
  this way the shipped `hooks/hooks.json` resolves `${CLAUDE_PLUGIN_ROOT}` itself — no absolute path
  needed (FR-009). `claude plugin validate .` validates the marketplace too.
- **Alternatives considered**: settings.json absolute-path hook (the v0.1 manual method — rejected for
  distribution: brittle, not shareable); separate marketplace repo (rejected: needless second repo).

## Decision 6: Demo as a self-contained animated SVG

- **Decision**: Hand-author `assets/demo.svg` with SMIL/CSS-timed reveals showing the flow
  (session ends → file appears → run → self-destructs) and embed it in the README.
- **Rationale**: Local tooling check: `vhs` and `agg` are **not installed**; `asciinema` is, but `.cast`
  doesn't render inline on GitHub and converting to GIF needs `agg`. An animated SVG renders directly in
  the README with zero viewer dependencies and no local recording tooling.
- **Alternatives considered**: `vhs` GIF (rejected: tool not installed, pulls ttyd+ffmpeg); asciinema
  link (rejected: not inline); committing a binary GIF produced elsewhere (rejected: not reproducible here).

## Decision 7: CI via GitHub Actions on push

- **Decision**: `.github/workflows/test.yml` runs `sh tests/generate-resume.test.sh` on an
  `ubuntu-latest` runner on every push and pull request.
- **Rationale**: The suite is pure POSIX shell with no build step; an Ubuntu runner has `sh`, `git`,
  and `jq` available, so it also exercises the jq-present header path. Satisfies FR-012/SC-005.
- **Alternatives considered**: matrix across OSes (deferred: unnecessary for v0.2; the suite is
  shell-portable and the cost/benefit doesn't justify it yet).

## Resolved unknowns

| Unknown | Resolution |
|---------|------------|
| Where is the last prompt? | transcript `last-prompt` entry, `lastPrompt` field |
| Parse with what? | `jq` if present, else omit the line |
| Avoid header injection? | dynamic values via `printf` args + quoted heredoc body |
| How to distribute? | `.claude-plugin/marketplace.json`, `source: "./"` |
| Install commands? | `marketplace add acrive82/resumeasy` → `install resumeasy@resumeasy` |
| Demo medium? | self-contained animated SVG (no `vhs`/`agg` locally) |
| CI? | GitHub Actions, Ubuntu, run shell suite on push/PR |
