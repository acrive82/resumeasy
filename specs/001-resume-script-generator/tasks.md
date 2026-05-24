---
description: "Task list for Resume Script Generator"
---

# Tasks: Resume Script Generator

**Input**: Design documents from `/specs/001-resume-script-generator/`
**Prerequisites**: plan.md (required), spec.md (required), research.md, data-model.md, contracts/

**Tests**: Included — plan.md specifies a `tests/` directory and a hook test script, so test tasks are generated per story.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1, US2, US3)

## Path Conventions

Single-project Claude Code plugin at repository root: `.claude-plugin/`, `hooks/`, `scripts/`, `tests/`.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Plugin skeleton and project hygiene

- [ ] T001 Create plugin directory structure at repo root: `.claude-plugin/`, `hooks/`, `scripts/`, `tests/fixtures/`
- [ ] T002 Create plugin manifest `.claude-plugin/plugin.json` with `name` (kebab-case), `version`, and `description`
- [ ] T003 [P] Add `resume_last_session.sh` to `.gitignore` so the generated artifact is never committed

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Wire the SessionEnd hook to an executable script before any behavior exists

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [ ] T004 Register the `SessionEnd` hook in `hooks/hooks.json` with a `command` entry pointing at `${CLAUDE_PLUGIN_ROOT}/scripts/generate-resume.sh` (matcher `""`, timeout `10`), per `contracts/session-end-hook-input.md`
- [ ] T005 Create executable `scripts/generate-resume.sh` (shebang `#!/bin/sh`, `set -eu`, `chmod 0755`) that reads the full stdin payload into a variable — no parsing logic yet

**Checkpoint**: Hook fires on session end and runs the script; ready for story implementation

---

## Phase 3: User Story 1 - Resume the last session with one command (Priority: P1) 🎯 MVP

**Goal**: On session end, write `resume_last_session.sh` into `cwd` containing a readable, safe `claude --resume '<session-id>'` command.

**Independent Test**: Feed the fixture payload to `scripts/generate-resume.sh`; assert `resume_last_session.sh` is created in the target dir, is executable, and contains the exact resume command for the fixture's `session_id`.

### Tests for User Story 1 ⚠️

> Write these FIRST and ensure they FAIL before implementation

- [ ] T006 [P] [US1] Create sample SessionEnd payload `tests/fixtures/session-end-input.json` with `session_id`, `cwd`, `transcript_path`, `hook_event_name`
- [ ] T007 [US1] In `tests/generate-resume.test.sh`, add a test that pipes the fixture into `scripts/generate-resume.sh` and asserts the generated script exists, is executable, and contains `claude --resume '<session_id>'`

### Implementation for User Story 1

- [ ] T008 [US1] In `scripts/generate-resume.sh`, extract `session_id` and `cwd` from the stdin JSON using POSIX `grep -oE`/`sed` (per research.md Decision 3)
- [ ] T009 [US1] In `scripts/generate-resume.sh`, validate `session_id` against `^[A-Fa-f0-9-]+$`; if missing/invalid, write no file and exit 0 (FR-008, FR-009)
- [ ] T010 [US1] In `scripts/generate-resume.sh`, resolve the target dir from `cwd` (fall back to current working dir if empty) and write `resume_last_session.sh` there with a readable comment header and the single-quoted `claude --resume '<session_id>'` command (FR-002, FR-004, FR-009)
- [ ] T011 [US1] In `scripts/generate-resume.sh`, `chmod 0755` the generated script so it is directly executable (FR-003)

**Checkpoint**: US1 fully functional — ending a session produces a runnable resume script (MVP)

---

## Phase 4: User Story 2 - No leftover scripts (Priority: P1)

**Goal**: The generated script self-deletes after a successful resume, and each session end overwrites any prior script so only the latest session is referenced.

**Independent Test**: Run a generated script whose resume command is stubbed to exit 0; assert the script removes itself. Re-run the hook with a different `session_id`; assert the file now references the new id.

### Tests for User Story 2 ⚠️

- [ ] T012 [US2] In `tests/generate-resume.test.sh`, add a test that runs the generated script with `claude` stubbed to exit 0 (via PATH shim) and asserts the script deletes itself
- [ ] T013 [US2] In `tests/generate-resume.test.sh`, add a test that invokes the hook twice with different `session_id` values and asserts a single `resume_last_session.sh` references the newest id

### Implementation for User Story 2

- [ ] T014 [US2] In the generated-script body emitted by `scripts/generate-resume.sh`, add `rm -- "$0"` after the resume command when it exits 0 (FR-005)
- [ ] T015 [US2] In `scripts/generate-resume.sh`, ensure the write overwrites any existing `resume_last_session.sh` (single artifact, newest session) (FR-007, FR-010)

**Checkpoint**: US1 + US2 both work — no stale scripts, exactly one up-to-date artifact

---

## Phase 5: User Story 3 - Safe behavior when resume fails (Priority: P2)

**Goal**: If the resume command fails, the generated script reports the failure, exits non-zero, and keeps itself for a retry.

**Independent Test**: Run a generated script whose resume command is stubbed to exit non-zero; assert the file still exists and the script exits with that non-zero code.

### Tests for User Story 3 ⚠️

- [ ] T016 [US3] In `tests/generate-resume.test.sh`, add a test that runs the generated script with `claude` stubbed to exit non-zero and asserts the script remains on disk and exits with the same non-zero code

### Implementation for User Story 3

- [ ] T017 [US3] In the generated-script body emitted by `scripts/generate-resume.sh`, branch on the resume exit code: on non-zero, print an error to stderr and `exit` with that code WITHOUT deleting the script (FR-006)

**Checkpoint**: All three stories independently functional

---

## Phase 6: Polish & Cross-Cutting Concerns

- [ ] T018 [P] Write `README.md` covering install/use, mirroring `specs/001-resume-script-generator/quickstart.md`
- [ ] T019 [P] Run `shellcheck` on `scripts/generate-resume.sh` and `tests/generate-resume.test.sh`; fix findings (Constitution IV)
- [ ] T020 Run the full `tests/generate-resume.test.sh` suite and the `quickstart.md` manual walkthrough; confirm SC-001…SC-005

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies
- **Foundational (Phase 2)**: Depends on Setup — BLOCKS all user stories
- **User Stories (Phase 3–5)**: All depend on Foundational. US1 is the MVP; US2 and US3 extend the generated-script body produced in US1.
- **Polish (Phase 6)**: Depends on all targeted stories

### User Story Dependencies

- **US1 (P1)**: Starts after Foundational. Establishes the generated-script body.
- **US2 (P1)**: Builds on US1's emitted script (adds self-delete + overwrite). Sequential after US1.
- **US3 (P2)**: Builds on US1's emitted script (adds failure branch). Independent of US2 logically, but both edit the same emit function in `scripts/generate-resume.sh`, so coordinate edits.

### Within Each User Story

- Tests written first and failing, then implementation
- US2/US3 touch the same emit logic in `scripts/generate-resume.sh` — avoid parallel edits to that file

### Parallel Opportunities

- T003 (gitignore) runs parallel to T001/T002 setup
- T006 (fixture) and test scaffolding are [P] vs unrelated files
- T018 (README) and T019 (shellcheck) in Polish are [P]
- US2 and US3 are logically independent but share `scripts/generate-resume.sh`; do not edit it in parallel

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Phase 1: Setup
2. Phase 2: Foundational (hook wired to script)
3. Phase 3: US1 — script generated on session end
4. **STOP and VALIDATE**: end a session, confirm a runnable `resume_last_session.sh` appears
5. Demo

### Incremental Delivery

1. Setup + Foundational → hook fires
2. US1 → resume script generated (MVP)
3. US2 → self-delete + overwrite
4. US3 → safe failure handling
5. Polish → docs, shellcheck, full validation

---

## Notes

- [P] = different files, no dependencies
- The plugin's only runtime output is one file (`resume_last_session.sh`); keep it that way (FR-010, Constitution III)
- Validate the session id before embedding; single-quote it (Constitution IV, FR-009)
- Commit after each task or logical group
