# 🪄 resumeasy

> Close Claude Code. Reopen it exactly where you left off. One command. Zero memory required.

You know the drill: you end a Claude Code session, come back later, and... what was that
`--resume` id again? **resumeasy** kills that friction. Every time a session ends, it drops a
ready-to-run `resume_last_session.sh` right in your working directory. Run it, you're back in.
And then — *poof* — the script deletes itself so nothing stale ever lingers.

```text
   end session  ─────▶  resume_last_session.sh appears
        ▲                          │
        │                      ./resume_last_session.sh
        │                          ▼
        └────────────────  back in your session  ──▶  script self-destructs 💨
```

## ✨ Why you'll like it

- **One command, no copy-paste.** Never hunt for a session id again.
- **Self-cleaning.** The script removes itself after a successful resume — no graveyard of stale `.sh` files.
- **Always current.** Each session end overwrites it, so it always points at your *latest* session.
- **Safe by design.** If the resume fails, the script stays put for a retry. The session id is validated and quoted, so it can't break (or hijack) the command.
- **Zero dependencies.** Pure POSIX shell. No `jq`, no runtime, no nonsense.
- **Tiny & readable.** `cat` it before you run it — it does exactly what it says.

## 🚀 Install

Try it for a single session:

```sh
claude --plugin-dir /path/to/resumeasy
```

Or wire it up permanently via a marketplace and:

```sh
claude plugin install resumeasy@<your-marketplace>
```

> Under the hood it's a [Claude Code plugin](https://code.claude.com/docs/en/plugins.md) that
> registers a `SessionEnd` hook — nothing more.

## 🎬 Use it

1. Work in Claude Code as usual.
2. Quit the session.
3. There it is:
   ```sh
   cat resume_last_session.sh   # peek — see the exact command
   ./resume_last_session.sh     # resume, then it cleans up after itself
   ```

A generated script looks like this:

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

## 🧪 Tests

```sh
sh tests/generate-resume.test.sh
```

Covers generation, the no-script-for-invalid-id guard, self-delete on success, overwrite with the
newest id, and keep-on-failure with the right exit code.

## 🛠️ How it's built

```text
.claude-plugin/plugin.json   # manifest
hooks/hooks.json             # registers the SessionEnd hook
scripts/generate-resume.sh   # the hook itself
```

Designed and built spec-first — the full spec, plan, and tasks live under
[`specs/`](specs/001-resume-script-generator/).

## 📄 License

MIT
