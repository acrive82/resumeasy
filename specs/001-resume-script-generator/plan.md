# Implementation Plan: Resume Script Generator

**Branch**: `001-resume-script-generator` | **Date**: 2026-05-24 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/001-resume-script-generator/spec.md`

## Summary

A small Claude Code plugin that registers a `SessionEnd` hook. When a session ends, the hook
script reads the session payload from stdin, extracts the `session_id` and `cwd`, and writes a
human-readable `resume_last_session.sh` into the working directory containing
`claude --resume <session-id>`. The generated script runs the resume command and deletes itself
only if the resume exits successfully; on failure it stays on disk for a retry. No file is
written when no usable session id is available, and any prior script is overwritten so only the
latest session is ever referenced.

## Technical Context

**Language/Version**: POSIX shell (`/bin/sh`), targeting bash-compatible shells  
**Primary Dependencies**: None beyond standard POSIX utilities (`grep`, `sed`, `rm`, `printf`); the Claude Code CLI is the runtime host  
**Storage**: A single generated file `resume_last_session.sh` in the session's working directory; no database, no config state  
**Testing**: `bats` or plain shell assertion scripts exercising the hook script and the generated script's success/failure/self-delete paths  
**Target Platform**: Any environment running the Claude Code CLI (macOS, Linux) with a POSIX shell  
**Project Type**: Single-project Claude Code plugin (hook + generated shell artifact)  
**Performance Goals**: Hook completes well under the default hook timeout (target < 1s); negligible overhead at session end  
**Constraints**: No runtime dependencies beyond POSIX shell tools; generated script must be safe (quoted/validated session id) and self-cleaning  
**Scale/Scope**: One hook script + one generated artifact + plugin manifest; only the single most recent session is tracked

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **I. Radical Simplicity (NON-NEGOTIABLE)** — PASS. Design is one hook script, one manifest,
  one generated artifact. No frameworks, no config, no runtime deps. JSON parsing uses POSIX
  `grep`/`sed` rather than adding `jq`.
- **II. Single Responsibility** — PASS. The plugin only generates the resume script on session
  end. No session listing, history browsing, or analytics.
- **III. Self-Cleaning Artifacts (NON-NEGOTIABLE)** — PASS. The generated script `rm`s itself
  after a successful resume; each session end overwrites the script; no other persistent files
  are created.
- **IV. Safe & Portable Shell (NON-NEGOTIABLE)** — PASS. Generated script is POSIX `sh`; the
  session id is validated against an allowed charset and embedded quoted; the script exits
  non-zero and does NOT self-delete if the resume fails.
- **V. User Transparency** — PASS. Generated script is plain, readable, and shows the exact
  `claude --resume <id>` command; the plugin's only side effects are writing and (on success)
  deleting that one script.

**Result**: No violations. Complexity Tracking section left empty.

## Project Structure

### Documentation (this feature)

```text
specs/001-resume-script-generator/
├── plan.md              # This file (/speckit-plan command output)
├── research.md          # Phase 0 output (/speckit-plan command)
├── data-model.md        # Phase 1 output (/speckit-plan command)
├── quickstart.md        # Phase 1 output (/speckit-plan command)
├── contracts/           # Phase 1 output (/speckit-plan command)
│   ├── session-end-hook-input.md   # stdin payload contract consumed from Claude Code
│   └── resume-script.md            # contract for the generated resume_last_session.sh
└── tasks.md             # Phase 2 output (/speckit-tasks command - NOT created by /speckit-plan)
```

### Source Code (repository root)

```text
.claude-plugin/
└── plugin.json                 # Plugin manifest (name, version, description)

hooks/
└── hooks.json                  # Registers the SessionEnd hook → scripts/generate-resume.sh

scripts/
└── generate-resume.sh          # Hook: reads stdin JSON, writes resume_last_session.sh to cwd

tests/
├── generate-resume.test.sh     # Unit/integration tests for the hook script
└── fixtures/
    └── session-end-input.json  # Sample SessionEnd stdin payload for tests
```

**Structure Decision**: Single-project Claude Code plugin laid out at the repository root per
the official plugin conventions: the manifest in `.claude-plugin/plugin.json`, hook registration
in `hooks/hooks.json`, and the executable hook in `scripts/`. The plugin produces exactly one
runtime artifact (`resume_last_session.sh`) in the user's working directory — that artifact is
generated, never committed. Tests live under `tests/` and drive the hook script with a fixture
payload.

## Complexity Tracking

> No constitution violations. Nothing to justify.
