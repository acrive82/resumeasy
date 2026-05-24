# Phase 0 Research: Resume Script Generator

All technical unknowns from the Technical Context are resolved below. Sources: official Claude
Code docs — [Plugins](https://code.claude.com/docs/en/plugins.md),
[Hooks Reference](https://code.claude.com/docs/en/hooks.md),
[Plugins Reference](https://code.claude.com/docs/en/plugins-reference.md).

## Decision 1: Use a `SessionEnd` hook (not `Stop`)

- **Decision**: Register the hook on the `SessionEnd` event.
- **Rationale**: `SessionEnd` fires once when the entire session terminates (user quits/exits) —
  exactly when we want to write the resume pointer. `Stop` fires at the end of *every* assistant
  turn, which would rewrite the script constantly and is the wrong granularity.
- **Alternatives considered**: `Stop` (rejected: fires per-turn, not per-session; can also block
  the turn, which we never want).

## Decision 2: Hook input is read from stdin JSON; use `session_id` and `cwd`

- **Decision**: The hook script reads the JSON payload from stdin and extracts `session_id`
  (the resume target) and `cwd` (where to write `resume_last_session.sh`).
- **Rationale**: Claude Code passes hooks a JSON payload on stdin with common fields including
  `session_id`, `cwd`, `transcript_path`, and `hook_event_name`. `session_id` is the exact value
  to pass to `claude --resume`. Writing to `cwd` matches the spec's "working directory".
- **Alternatives considered**: Reading env vars (rejected: stdin JSON is the documented contract);
  hardcoding a path (rejected: violates "working directory" requirement and portability).

## Decision 3: Parse JSON with POSIX `grep`/`sed`, not `jq`

- **Decision**: Extract `session_id` and `cwd` using POSIX `grep -oE` / `sed`, then validate.
- **Rationale**: Constitution Principle I (Radical Simplicity) and the "no runtime dependencies"
  constraint. `jq` is not guaranteed to be installed; depending on it adds a failure mode. We only
  need two scalar string fields, which POSIX tools extract reliably. The extracted `session_id` is
  then validated against an allowed charset (Decision 5), eliminating the robustness gap.
- **Alternatives considered**: `jq` (rejected: extra dependency for a trivial extraction);
  embedding a JSON parser (rejected: massive over-engineering).

## Decision 4: Self-delete only on successful resume

- **Decision**: The generated `resume_last_session.sh` runs `claude --resume <id>`; if that exits
  `0`, the script removes itself (`rm -- "$0"`); otherwise it prints an error and exits non-zero
  *without* deleting itself.
- **Rationale**: Satisfies FR-005/FR-006 and Constitution Principle III/IV. A failed resume must
  leave the script available for retry; a successful one must not leave a stale pointer.
- **Alternatives considered**: Always delete (rejected: loses the pointer on failure); never delete
  (rejected: violates self-cleaning requirement).

## Decision 5: Validate the session id before embedding

- **Decision**: Accept the `session_id` only if it matches a conservative charset (hex digits and
  hyphens, i.e. a UUID-like token). If it does not match, treat it as "no usable id" and write no
  script (FR-008). The validated id is embedded inside single quotes in the generated command.
- **Rationale**: Constitution Principle IV (Safe & Portable Shell) and FR-009 — the id must not be
  able to alter or break the command. Claude session ids are UUIDs, so the charset restriction is
  safe in practice and turns malformed input into a no-op rather than an injection risk.
- **Alternatives considered**: Trusting the id verbatim (rejected: injection/quoting risk);
  escaping arbitrary content (rejected: more complex than validating a known-format token).

## Decision 6: Plugin packaging

- **Decision**: Ship as a standard Claude Code plugin: `.claude-plugin/plugin.json` manifest +
  `hooks/hooks.json` registering the `SessionEnd` command hook pointing at `scripts/generate-resume.sh`.
- **Rationale**: This is the documented, minimal plugin layout. `plugin.json` requires only `name`;
  `version`/`description` are optional but included for clarity. Hooks belong in `hooks/hooks.json`,
  not inside `.claude-plugin/`.
- **Alternatives considered**: Inline `hooks` key in `plugin.json` (acceptable, but a separate
  `hooks/hooks.json` keeps the manifest minimal and the hook config self-contained); a user-level
  `settings.json` hook (rejected: not distributable as a plugin).

## Resolved unknowns

| Unknown | Resolution |
|---------|------------|
| Which event fires at session end? | `SessionEnd` |
| How does the hook get the session id? | `session_id` field in stdin JSON |
| Where to write the script? | `cwd` field in stdin JSON |
| JSON parsing approach? | POSIX `grep`/`sed`, no `jq` |
| How to avoid injection? | Validate id charset + single-quote embed |
| When to self-delete? | Only when `claude --resume` exits 0 |
