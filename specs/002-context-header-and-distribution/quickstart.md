# Quickstart: Context Header & Distribution (v0.2)

## What's new in v0.2

1. **Context header** — the generated `resume_last_session.sh` now tells you *when*, *which branch*,
   and *what you last asked*, so you recognise the session at a glance.
2. **One-line install** — add the marketplace and install the plugin; no cloning, no absolute paths.
3. **Project polish** — CI runs the tests on every push; the README shows badges and an animated demo.

## Install via marketplace

```sh
claude plugin marketplace add acrive82/resumeasy
claude plugin install resumeasy@resumeasy
```

Confirm:

```sh
claude plugin list        # resumeasy should be listed
```

End a session → `resume_last_session.sh` appears in your working directory, now with a header:

```sh
#!/bin/sh
# resume_last_session.sh — resumes the most recent Claude Code session, then self-destructs.
# Generated automatically by the resumeasy plugin. Read it before running if you like.
# Generated  : 2026-05-24 17:38:07
# Git branch : main
# Last prompt: wire up the billing webhook
set -eu

session_id='…'
...
```

## Verify (maps to spec)

| Check | Expected | Spec |
|-------|----------|------|
| Header shows time + branch + last prompt (git repo, jq present) | all three lines present | SC-001 |
| Script valid with/without optional lines | `sh -n` passes either way | SC-002 |
| Non-git dir | no `# Git branch` line, still valid | US1 #2 |
| No transcript / no jq | no `# Last prompt` line, still valid | US1 #3 |
| Install in two commands | plugin listed, no path edits | SC-003 |
| Session end after install | script generated, no absolute path | SC-004 |
| Push triggers CI; broken test → red | pipeline reports pass/fail | SC-005 |
| README badges + demo | build/license/version badges + animated demo | SC-006 |

## Run the tests locally

```sh
sh tests/generate-resume.test.sh
```

Now also covers the context header (presence of `# Generated`, the last-prompt line when `jq` is
available, and that the generated script stays valid).

## Validate the plugin + marketplace

```sh
claude plugin validate .
```
