# Contract: Generated Script Context Header (produced)

**Direction**: plugin hook → the generated `resume_last_session.sh`
**Consumer**: the user reading the script before running it.

## Required shape

The header is a contiguous block of comment lines immediately after the shebang and the two existing
description comments, before `set -eu`:

```sh
#!/bin/sh
# resume_last_session.sh — resumes the most recent Claude Code session, then self-destructs.
# Generated automatically by the resumeasy plugin. Read it before running if you like.
# Generated  : 2026-05-24 17:38:07
# Git branch : main
# Last prompt: wire up the billing webhook
set -eu

session_id='9ff8d5dd-f2b2-460f-b33b-b9dd680d4d5c'

if claude --resume "$session_id"; then
  rm -- "$0"
else
  status=$?
  echo "resume failed (exit $status); keeping $0 for retry" >&2
  exit "$status"
fi
```

## Rules

| Field | When present | When omitted |
|-------|--------------|--------------|
| `# Generated  :` | normally always | only if `date` fails |
| `# Git branch :` | target dir is a git repo | target dir is not a repo (no line, no placeholder) |
| `# Last prompt:` | `jq` present AND a `last-prompt` entry exists AND non-empty | otherwise (no line) |

## Guarantees

- The script remains **executable** and **syntactically valid** (`sh -n`) with any combination of
  header lines present or absent.
- Header values cannot alter or break the resume command (emitted via `printf` arguments; the body is
  a quoted heredoc). A prompt containing `$(...)`, backticks, quotes, or non-ASCII is rendered inert.
- The snippet is a single line, truncated (~100 chars).
- All v0.1 behaviours are unchanged (resume command, self-delete on success, keep on failure,
  overwrite, no-script-for-invalid-id).

## Test hooks

- Feed a SessionEnd payload whose `transcript_path` points at a JSONL containing a `last-prompt` entry;
  assert the generated script contains `# Generated`, the prompt text (when `jq` present), and passes
  `sh -n`.
- Feed a payload whose target dir is not a git repo; assert no `# Git branch` line and the script is
  still valid.
