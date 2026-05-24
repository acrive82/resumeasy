# Phase 1 Data Model: Context Header & Distribution (v0.2)

No database. The new "data" is: extra fields read from the transcript, the header block written into
the generated script, and two static metadata/asset files.

## Entity: Context Header (produced, part of the generated script)

A block of comment lines prepended above `set -eu` in `resume_last_session.sh`.

| Line | Source | Required? | Rule |
|------|--------|-----------|------|
| `# Generated  : <ts>` | `date` at hook time | Always (best-effort) | Omitted only if `date` fails |
| `# Git branch : <branch>` | `git -C <cwd> rev-parse --abbrev-ref HEAD` | When `<cwd>` is a git repo | Omitted (no placeholder) otherwise |
| `# Last prompt: <snippet>` | transcript `last-prompt`.`lastPrompt` | Best-effort | Omitted if no `jq` / no entry / empty |

**Validation / safety rules**:

- Every header line is a shell comment (`#…`); the script must remain syntactically valid and executable.
- Dynamic values are emitted as `printf` arguments → never evaluated as shell (FR-006).
- The prompt snippet is collapsed to a single line (CR/LF/TAB → space) and truncated to ~100 chars (FR-005).

## Entity: Transcript `last-prompt` record (consumed)

One line of the JSONL file at `transcript_path`.

| Field | Type | Used? |
|-------|------|-------|
| `type` | string | filter on `"last-prompt"` |
| `lastPrompt` | string | **the snippet source** |
| `leafUuid` | string | ignored |
| `sessionId` | string | ignored |

Rule: take the **last** `last-prompt` entry in the file (most recent prompt).

## Entity: Marketplace definition (`.claude-plugin/marketplace.json`)

| Field | Value |
|-------|-------|
| `name` | `resumeasy` (the marketplace name; used as `…@resumeasy` on install) |
| `owner.name` | maintainer name |
| `plugins[0].name` | `resumeasy` |
| `plugins[0].source` | `"./"` (plugin is the repo root) |
| `plugins[0].description` | short description |

Rule: must pass `claude plugin validate .`; plugin name must match `.claude-plugin/plugin.json`.

## Entity: CI workflow (`.github/workflows/test.yml`)

| Aspect | Value |
|--------|-------|
| Trigger | `push` and `pull_request` |
| Runner | `ubuntu-latest` |
| Step | `sh tests/generate-resume.test.sh` |
| Outcome | non-zero test exit → failed run (red); zero → passing (green) |

## Entity: Demo asset (`assets/demo.svg`)

| Aspect | Value |
|--------|-------|
| Format | self-contained animated SVG (no external refs) |
| Content | the flow: session ends → `resume_last_session.sh` appears → run it → self-destructs |
| Embedding | referenced from `README.md`; renders inline on GitHub |

## Invariants (carried over from v0.1, must still hold)

- Exactly one `resume_last_session.sh`, overwritten each session end.
- Self-deletes on successful resume; kept on failure with the resume's exit code.
- No script written for an invalid/missing session id.
- The plugin produces no persistent file other than that single script.
