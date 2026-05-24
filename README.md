# resumeasy

A tiny Claude Code plugin. When a session ends, it drops a `resume_last_session.sh`
into your working directory. Run it to jump straight back into your last session —
it deletes itself once the resume succeeds.

## How it works

The plugin registers a `SessionEnd` hook. On session end the hook reads the session
payload, takes the `session_id`, and writes a small, readable script:

```sh
#!/bin/sh
# resume_last_session.sh — resumes the most recent Claude Code session, then self-destructs.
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

- **One file, always current** — each session end overwrites the script with the latest session.
- **Self-cleaning** — after a successful resume the script removes itself, so no stale pointer lingers.
- **Safe on failure** — if the resume fails, the script stays put so you can retry.
- **No dependencies** — pure POSIX shell; the session id is validated before being embedded.

## Install (local development)

This repo is laid out as a Claude Code plugin:

```text
.claude-plugin/plugin.json   # manifest
hooks/hooks.json             # registers the SessionEnd hook
scripts/generate-resume.sh   # the hook itself
```

Add it to Claude Code via your plugin marketplace or local plugin path
(see https://code.claude.com/docs/en/plugins.md), then confirm the `SessionEnd`
hook is registered.

## Use it

1. Work in a Claude Code session.
2. Quit/exit the session.
3. A `resume_last_session.sh` is now in your working directory:
   ```sh
   cat resume_last_session.sh   # see exactly what it will run
   ./resume_last_session.sh     # resume
   ```
4. After the resumed session ends successfully, the file is gone. If the resume
   failed, the file stays for a retry.

## Tests

```sh
sh tests/generate-resume.test.sh
```

Covers: script generation, no-script for invalid/missing id, self-delete on success,
overwrite with newest id, and keep-on-failure with the correct exit code.
