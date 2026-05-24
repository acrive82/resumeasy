# Implementation Plan: Context Header & Distribution (v0.2)

**Branch**: `002-context-header-and-distribution` | **Date**: 2026-05-24 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/002-context-header-and-distribution/spec.md`

## Summary

Extend the existing resumeasy plugin in three non-breaking ways: (1) the generated
`resume_last_session.sh` gains a readable comment header — generation timestamp, git branch (when
applicable), and a best-effort snippet of the last typed prompt pulled from the transcript's
`last-prompt` entry; (2) the repo ships a `.claude-plugin/marketplace.json` so it installs via
`claude plugin marketplace add acrive82/resumeasy` + `claude plugin install resumeasy@resumeasy`,
removing the absolute-path dependency; (3) a GitHub Actions workflow runs the shell test suite on
every push, and the README gains build/license/version badges plus a self-contained animated SVG demo.

## Technical Context

**Language/Version**: POSIX shell (`/bin/sh`); GitHub Actions YAML; static JSON/SVG  
**Primary Dependencies**: None at runtime for the core flow. The last-prompt snippet prefers `jq` and is omitted when `jq` is absent (graceful, no hard dependency). `git` and `date` are used best-effort.  
**Storage**: Unchanged — a single generated `resume_last_session.sh`; no persistent state  
**Testing**: Existing `tests/generate-resume.test.sh` extended with a context-header test; run in CI on an Ubuntu runner  
**Target Platform**: Claude Code CLI environments (macOS, Linux); CI on GitHub-hosted Ubuntu  
**Project Type**: Single-project Claude Code plugin (+ distribution metadata + dev CI)  
**Performance Goals**: Hook still completes well under the 10s hook timeout; header gathering adds negligible time  
**Constraints**: No new *runtime* hard dependency; header must not break the generated script or enable injection; v0.1 behaviour must not regress  
**Scale/Scope**: ~1 modified script, 1 modified test, 1 marketplace manifest, 1 CI workflow, 1 demo asset, README edits

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **I. Radical Simplicity (NON-NEGOTIABLE)** — PASS (with note). The header is a handful of comment
  lines. The only external tool introduced (`jq`, for the prompt snippet) is strictly best-effort and
  omitted when absent, so no *hard* runtime dependency is added. Marketplace metadata and CI are
  packaging/dev concerns, not runtime complexity.
- **II. Single Responsibility** — PASS. The header is still "generate the resume script, well".
  Distribution and CI don't add new runtime responsibilities to the plugin.
- **III. Self-Cleaning Artifacts (NON-NEGOTIABLE)** — PASS. Still one generated artifact, still
  self-deletes on success; nothing new is left on disk by the plugin.
- **IV. Safe & Portable Shell (NON-NEGOTIABLE)** — PASS. Dynamic header values are emitted via
  `printf` arguments (never evaluated as shell) and the static body uses a quoted heredoc, so prompt
  text / branch names cannot inject or break the command. Snippet is sanitised to one truncated line.
- **V. User Transparency** — PASS. The header *increases* transparency: the user can see when, where,
  and about what the session was, before running it.

**Result**: No violations. Complexity Tracking empty.

## Project Structure

### Documentation (this feature)

```text
specs/002-context-header-and-distribution/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output
│   ├── resume-script-header.md   # the header block contract
│   └── marketplace.md            # marketplace.json + install contract
└── tasks.md             # /speckit-tasks output (later)
```

### Source Code (repository root)

```text
.claude-plugin/
├── plugin.json                 # (existing)
└── marketplace.json            # NEW: lists this repo's plugin for install

hooks/hooks.json                # (existing)

scripts/
└── generate-resume.sh          # MODIFIED: emit context header; safe printf-based build

tests/
├── generate-resume.test.sh     # MODIFIED: add context-header test
└── fixtures/
    ├── session-end-input.json  # (existing)
    └── transcript-sample.jsonl # NEW: transcript with a last-prompt entry

.github/workflows/
└── test.yml                    # NEW: run the shell test suite on every push

assets/
└── demo.svg                    # NEW: self-contained animated demo for the README

README.md                       # MODIFIED: badges, animated demo, marketplace install
```

**Structure Decision**: Keep the established single-project plugin layout and add only what each story
needs: distribution metadata under `.claude-plugin/`, a dev-only CI workflow under `.github/workflows/`,
and a self-contained `assets/demo.svg` (chosen because `vhs`/`agg` are unavailable locally and an
animated SVG renders directly in the GitHub README with zero viewer dependencies). The hook script is
restructured to build the generated file from `printf` (dynamic, safe) + a quoted heredoc (static body),
preserving all v0.1 guarantees.

## Complexity Tracking

> No constitution violations. Nothing to justify.
