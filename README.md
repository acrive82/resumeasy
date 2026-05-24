# 🪄 resumeasy

[![tests](https://github.com/acrive82/resumeasy/actions/workflows/test.yml/badge.svg)](https://github.com/acrive82/resumeasy/actions/workflows/test.yml)
[![license](https://img.shields.io/github/license/acrive82/resumeasy)](LICENSE)
[![release](https://img.shields.io/github/v/release/acrive82/resumeasy?sort=semver)](https://github.com/acrive82/resumeasy/releases)

> Close Claude Code. Reopen it exactly where you left off. One command. Zero memory required.

You know the drill: you end a Claude Code session, come back later, and... what was that
`--resume` id again? **resumeasy** kills that friction. Every time a session ends, it drops a
ready-to-run `resume_last_session.sh` right in your working directory. Run it, you're back in.
And then — *poof* — the script deletes itself so nothing stale ever lingers.

![resumeasy demo](assets/demo.svg)

## ✨ Why you'll like it

- **One command, no copy-paste.** Never hunt for a session id again.
- **Self-cleaning.** The script removes itself after a successful resume — no graveyard of stale `.sh` files.
- **Always current.** Each session end overwrites it, so it always points at your *latest* session.
- **Context at a glance.** A readable header shows *when*, *which git branch*, and *what you last asked* — so you know which session you're resuming.
- **Safe by design.** If the resume fails, the script stays put for a retry. The session id is validated and quoted, so it can't break (or hijack) the command.
- **Dependency-free core.** Pure POSIX shell. `jq` is used only for the optional last-prompt line, and gracefully skipped if it's missing.
- **Tiny & readable.** `cat` it before you run it — it does exactly what it says.

## 🚀 Install

Add the marketplace and install — two commands, no cloning, no absolute paths:

```sh
claude plugin marketplace add acrive82/resumeasy
claude plugin install resumeasy@resumeasy
```

Confirm it's active:

```sh
claude plugin list        # resumeasy should be listed
```

Just want to try it for a single session?

```sh
claude --plugin-dir /path/to/resumeasy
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

A generated script looks like this — note the context header so you recognise the session at a glance:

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

> The `Git branch` line appears when you're in a repo; the `Last prompt` line appears when `jq` is
> available. Both degrade gracefully — the resume itself never depends on them.

## 🧪 Tests

```sh
sh tests/generate-resume.test.sh
```

Covers generation, the context header, the no-script-for-invalid-id guard, self-delete on success,
overwrite with the newest id, and keep-on-failure with the right exit code. The same suite runs in CI
on every push.

## 🛠️ How it's built

```text
.claude-plugin/plugin.json      # plugin manifest
.claude-plugin/marketplace.json # makes it installable from this repo
hooks/hooks.json                # registers the SessionEnd hook
scripts/generate-resume.sh      # the hook itself
.github/workflows/test.yml      # CI: runs the test suite on every push
```

Designed and built spec-first — the full specs, plans, and tasks live under
[`specs/`](specs/).

## 📄 License

MIT
