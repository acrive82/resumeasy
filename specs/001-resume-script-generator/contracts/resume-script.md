# Contract: Generated `resume_last_session.sh` (produced)

**Direction**: plugin hook → user (file written to `<cwd>`)
**Consumer**: the user, who executes it from a shell.

## Required properties

1. **Location**: `<cwd>/resume_last_session.sh`.
2. **Executable**: file mode allows direct execution (`chmod 0755`).
3. **Readable**: plain POSIX `sh`, with the exact resume command visible on its own line.
4. **Self-identifying**: a short comment header states what the script does.

## Required behavior

| Condition | Required outcome |
|-----------|------------------|
| Script run, `claude --resume` exits `0` | Script removes itself (`rm -- "$0"`) after resume. |
| Script run, `claude --resume` exits non-zero | Script prints an error to stderr, exits with the resume's exit code, and does **not** delete itself. |
| Script run twice after success | Second run finds no file (already deleted) — no stale resume. |

## Reference shape (illustrative, not prescriptive)

```sh
#!/bin/sh
# resume_last_session.sh — resumes the most recent Claude Code session, then self-destructs.
set -eu

session_id='9ff8d5dd-f2b2-460f-b33b-b9dd680d4d5c'

claude --resume "$session_id"
status=$?

if [ "$status" -eq 0 ]; then
  rm -- "$0"
else
  echo "resume failed (exit $status); keeping $0 for retry" >&2
  exit "$status"
fi
```

## Safety contract

- `session_id` is embedded as a single-quoted literal and is pre-validated against
  `^[A-Fa-f0-9-]+$`, so it cannot break or extend the command (FR-009).
- No data other than the validated session id is interpolated into the script.
