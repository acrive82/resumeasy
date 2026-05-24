---
description: "Task list for Context Header & Distribution (v0.2)"
---

# Tasks: Context Header & Distribution (v0.2)

**Input**: Design documents from `/specs/002-context-header-and-distribution/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/

**Tests**: Included — the project ships a shell test suite; US1 extends it (per plan.md).

**Organization**: Tasks grouped by user story for independent implementation and testing.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: US1 (context header), US2 (distribution), US3 (project polish)

## Path Conventions

Single-project Claude Code plugin at repo root: `.claude-plugin/`, `hooks/`, `scripts/`, `tests/`,
`.github/workflows/`, `assets/`.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Test fixtures and asset location needed by the stories

- [ ] T001 [P] Create `tests/fixtures/transcript-sample.jsonl` containing a `user` line and a `last-prompt` line (`{"type":"last-prompt","lastPrompt":"<sample>","sessionId":"..."}`) per data-model.md
- [ ] T002 [P] Create the `assets/` directory for the demo asset

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: None beyond v0.1, which is already in place

> v0.1 (hook script, hooks.json, plugin.json, test suite) is the foundation and already exists. No
> blocking foundational work is required before the v0.2 stories. Proceed to user stories.

---

## Phase 3: User Story 1 - Context header in the generated script (Priority: P1) 🎯 MVP

**Goal**: The generated `resume_last_session.sh` carries a readable header — generation time, git
branch (when applicable), best-effort last-prompt snippet — without breaking any v0.1 guarantee.

**Independent Test**: Feed a SessionEnd payload (transcript with a `last-prompt`) to the hook; assert
the script contains `# Generated`, the prompt text (when jq present), omits `# Git branch` in a
non-repo dir, and passes `sh -n` in all cases.

### Tests for User Story 1 ⚠️

> Write/extend tests FIRST; ensure the new ones fail before implementing.

- [ ] T003 [US1] In `tests/generate-resume.test.sh`, add a context-header test: build a payload whose `transcript_path` points at `tests/fixtures/transcript-sample.jsonl`, run the hook, assert the generated script contains `# Generated`, contains the sample prompt text **when `jq` is available**, and passes `sh -n`
- [ ] T004 [US1] In `tests/generate-resume.test.sh`, add a non-git-dir assertion: generated script has no `# Git branch` line yet still passes `sh -n` (graceful omission)

### Implementation for User Story 1

- [ ] T005 [US1] In `scripts/generate-resume.sh`, extract `transcript_path` from the stdin payload (reuse `json_string_field`)
- [ ] T006 [US1] In `scripts/generate-resume.sh`, gather best-effort context: `generated_at` via `date`; `branch` via `git -C "$target_dir" rev-parse --abbrev-ref HEAD` (empty if not a repo); `last_prompt` via `jq` over the transcript's last `last-prompt` entry (empty if no jq/entry)
- [ ] T007 [US1] In `scripts/generate-resume.sh`, add a `sanitize()` that collapses CR/LF/TAB to spaces and truncates to ~100 chars; apply to `branch` and `last_prompt` (FR-005)
- [ ] T008 [US1] In `scripts/generate-resume.sh`, rebuild the file emission: dynamic lines (shebang, comments, conditional `# Generated`/`# Git branch`/`# Last prompt`, `session_id='...'`) via `printf` arguments; the static resume/self-delete body via a `<<'BODY'` quoted heredoc — guarding against `set -e` on the conditional `printf` lines with `if ...; then ...; fi` (FR-001..FR-006)
- [ ] T009 [US1] Run `tests/generate-resume.test.sh` and `sh -n` on a generated sample; confirm all v0.1 tests still pass and the header tests pass (FR-007)

**Checkpoint**: US1 done — generated script has a safe, readable header; no v0.1 regression.

---

## Phase 4: User Story 2 - Install from GitHub via marketplace (Priority: P1)

**Goal**: The repo installs as a Claude Code marketplace plugin with no absolute paths.

**Independent Test**: `claude plugin validate .` passes; documented add+install commands work against
the public repo and a session end then generates the script with no absolute path configured.

### Implementation for User Story 2

- [ ] T010 [US2] Create `.claude-plugin/marketplace.json` with `name: resumeasy`, `owner.name`, and a `plugins[0]` entry `{name: resumeasy, source: "./", description: ...}` per contracts/marketplace.md
- [ ] T011 [US2] Run `claude plugin validate .`; fix any schema/cross-check issues until it passes (FR-010)
- [ ] T012 [US2] Verify the plugin loads from the repo as a package: `claude --plugin-dir .` in a temp dir, end a headless session, assert `resume_last_session.sh` is generated with no absolute path involved (FR-009)

**Checkpoint**: US2 done — installable, validated, path-independent.

---

## Phase 5: User Story 3 - Trust at a glance (Priority: P2)

**Goal**: CI runs the suite on every push; README shows badges + an animated demo.

**Independent Test**: A push triggers the pipeline running the suite (red on a broken test); the README
renders badges and the demo.

### Implementation for User Story 3

- [ ] T013 [P] [US3] Create `.github/workflows/test.yml`: on `push` and `pull_request`, `ubuntu-latest`, run `sh tests/generate-resume.test.sh` (FR-012)
- [ ] T014 [P] [US3] Create `assets/demo.svg`: a self-contained animated SVG of the flow (session ends → script appears → run → self-destructs) (FR-014)
- [ ] T015 [US3] Update `README.md`: add CI/license/version badges at the top, embed `assets/demo.svg`, and add the marketplace install section from contracts/marketplace.md (FR-013, FR-011)

**Checkpoint**: US3 done — green CI badge, visible demo, install docs.

---

## Phase 6: Polish & Cross-Cutting Concerns

- [ ] T016 Sync docs: bump `.claude-plugin/plugin.json` version to `0.2.0`; update `specs/.../quickstart.md` references if needed
- [ ] T017 Run `sh -n` / `shellcheck` (if available) on `scripts/generate-resume.sh` and `tests/generate-resume.test.sh`; full suite green
- [ ] T018 Tag and release `v0.2.0` after merge; confirm CI badge is green on the default branch

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: fixtures/asset dir — quick, no deps
- **Foundational (Phase 2)**: none (v0.1 already in place)
- **US1 (Phase 3)**: needs T001 fixture; otherwise independent
- **US2 (Phase 4)**: independent of US1 (different files: `.claude-plugin/marketplace.json`)
- **US3 (Phase 5)**: CI (T013) and demo (T014) independent; README (T015) should come after US2 so it can document the real install commands
- **Polish (Phase 6)**: after the targeted stories

### User Story Dependencies

- **US1 (P1)**: edits `scripts/generate-resume.sh` + tests
- **US2 (P1)**: adds `.claude-plugin/marketplace.json` — no overlap with US1, can run in parallel
- **US3 (P2)**: adds CI + demo + README — README references US2's install commands

### Parallel Opportunities

- T001 + T002 (setup) in parallel
- US1 and US2 touch disjoint files → can proceed in parallel
- T013 (CI) + T014 (demo) in parallel
- README (T015) is sequential after US2 to document accurate install steps

---

## Implementation Strategy

### MVP First (User Story 1)

1. Phase 1 setup (fixture) → Phase 3 (header) → validate v0.1 not regressed → demo the richer script.

### Incremental Delivery

1. Setup → US1 (context header) → US2 (installable) → US3 (CI + README + demo) → Polish (version + release).

---

## Notes

- The header implementation is partly prototyped and stashed (`git stash`); reuse/verify it under T005–T009.
- Keep the runtime dependency-free: `jq` is best-effort only; the core flow must work without it.
- Dynamic header values MUST be emitted via `printf` args, never an unquoted heredoc (injection safety).
- Commit after each story; keep v0.1 guarantees green throughout.
