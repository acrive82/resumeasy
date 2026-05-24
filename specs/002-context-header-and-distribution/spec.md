# Feature Specification: Context Header & Distribution (v0.2)

**Feature Branch**: `002-context-header-and-distribution`  
**Created**: 2026-05-24  
**Status**: Draft  
**Input**: User description: "Miglioramenti v0.2 al plugin resumeasy: (1) lo script resume_last_session.sh generato include un'intestazione di contesto leggibile — data/ora, branch git, snippet dell'ultimo prompt; (2) il plugin diventa installabile dal repo GitHub come marketplace; (3) polish: CI che esegue la test suite a ogni push, e README con badge e demo animata."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Recognise which session a script will resume (Priority: P1)

A user accumulates work across several projects and days. When they open a `resume_last_session.sh`,
the bare session id tells them nothing. With a context header they can see — at a glance — *when*
the session ended, *which git branch* they were on, and *what they last asked*, so they can confirm
it's the session they want before running it.

**Why this priority**: This is the most direct day-to-day value-add of v0.2. It turns an opaque id
into a recognisable, trustworthy pointer, reinforcing the existing "read it before you run it" promise.

**Independent Test**: Feed a SessionEnd payload (with a transcript containing a last typed prompt) to
the generator; assert the produced script contains readable header lines for generation time, git
branch (when applicable), and the last prompt, and that the script is still valid and runnable.

**Acceptance Scenarios**:

1. **Given** a session ends in a git repository with a known last prompt, **When** the resume script
   is generated, **Then** its header shows the generation timestamp, the branch name, and a short
   snippet of the last prompt.
2. **Given** a session ends in a directory that is not a git repository, **When** the script is
   generated, **Then** the branch line is omitted (no error, no empty/placeholder line) and the rest
   of the header is still present.
3. **Given** the last prompt is unavailable or cannot be read, **When** the script is generated,
   **Then** the prompt line is omitted and the script is still produced and valid.
4. **Given** any header content, **When** the script is generated, **Then** the header is composed of
   comment lines only and the script remains executable and syntactically valid.

---

### User Story 2 - Install the plugin from GitHub in two commands (Priority: P1)

A new user discovers the repo and wants the plugin running without cloning, copying scripts, or
hand-editing settings with absolute paths. They add the marketplace and install the plugin; from then
on every session end generates the resume script.

**Why this priority**: Distribution is what turns a personal script into something others can adopt.
It also removes the brittle absolute-path dependency of the manual install.

**Independent Test**: From a clean machine/profile, run the documented add-marketplace and install
commands against the public repo; confirm the plugin is listed as installed and its SessionEnd hook
is active without any absolute paths in user configuration.

**Acceptance Scenarios**:

1. **Given** the public repository, **When** a user runs the documented "add marketplace" then
   "install plugin" commands, **Then** the plugin installs successfully and appears in the installed
   plugin list.
2. **Given** the plugin installed via the marketplace, **When** a session ends, **Then**
   `resume_last_session.sh` is generated — proving the shipped hook resolves its own script location
   without any user-provided absolute path.

---

### User Story 3 - Trust the project at a glance (Priority: P2)

A visitor lands on the repository. Automated checks, status badges, and a short animated demo let them
immediately see that the project works, is maintained, and what it does — before reading any code.

**Why this priority**: Credibility and clarity drive adoption, but they don't change the plugin's
behaviour, so this ranks below the functional stories.

**Independent Test**: Push a commit and observe the automated test pipeline run and report pass/fail;
view the README and confirm the badges reflect real status and the demo conveys the core flow.

**Acceptance Scenarios**:

1. **Given** a push to the repository, **When** the automated pipeline runs, **Then** it executes the
   project's test suite and reports a clear pass/fail outcome.
2. **Given** the README, **When** a visitor views it, **Then** it shows current status badges
   (build, license, version) and an animated demonstration of the resume flow.

---

### Edge Cases

- **No transcript / unreadable transcript**: the prompt line is omitted; generation still succeeds.
- **Very long last prompt**: the snippet is truncated to a single readable line; it never spans
  multiple lines or distorts the script.
- **Unusual characters in the prompt** (quotes, symbols, non-ASCII): the header stays a valid comment
  and cannot alter or break the generated command.
- **Marketplace install on a machine without optional niceties**: the core resume behaviour still
  works; only the optional context line(s) that depend on extra tooling may be absent.
- **CI on the supported runner(s)**: the suite runs and reports; a failing test fails the pipeline.

## Requirements *(mandatory)*

### Functional Requirements

#### Context header (US1)

- **FR-001**: The generated resume script MUST include a human-readable context header, composed only
  of comment lines, above the resume command.
- **FR-002**: The header MUST include the date and time the script was generated.
- **FR-003**: The header MUST include the git branch of the target directory when that directory is a
  git repository; it MUST omit the branch line otherwise (no placeholder, no error).
- **FR-004**: The header SHOULD include a short snippet of the user's last typed prompt for the
  session; when the last prompt is unavailable, the snippet line MUST be omitted.
- **FR-005**: The last-prompt snippet MUST be reduced to a single line and truncated to a reasonable
  length so it never breaks the script's readability or validity.
- **FR-006**: Header content MUST NOT be able to alter, extend, or break the resume command (no
  injection via prompt text, branch name, or timestamps).
- **FR-007**: Adding the header MUST NOT change the existing guarantees: correct `claude --resume`
  command, self-delete on success, keep-on-failure, single overwritten artifact, no script for an
  invalid/missing session id.

#### Distribution (US2)

- **FR-008**: The repository MUST be installable as a Claude Code plugin marketplace via the standard
  add-marketplace and install commands, referencing the public repo.
- **FR-009**: When installed via the marketplace, the plugin's session-end hook MUST locate its own
  script without relying on any user-provided absolute path.
- **FR-010**: The marketplace/plugin definition MUST pass the platform's plugin validation.
- **FR-011**: Documentation MUST give the exact end-user commands to add the marketplace and install
  the plugin.

#### Project polish (US3)

- **FR-012**: A continuous-integration pipeline MUST run the project's test suite automatically on each
  push to the repository and report a pass/fail result.
- **FR-013**: The README MUST display status badges reflecting build status, license, and version.
- **FR-014**: The README MUST include an animated demonstration of the resume flow (session ends →
  script appears → run → self-deletes).

### Key Entities *(include if feature involves data)*

- **Context header**: The block of comment lines prepended to the generated resume script —
  generation timestamp, optional git branch, optional last-prompt snippet.
- **Last-prompt snippet**: A short, single-line, truncated representation of the user's most recent
  typed prompt for the session, sourced from the session transcript.
- **Marketplace definition**: The metadata that lists this repository's plugin so the platform can
  install it by name from the public repo.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Given a session that ended in a git repo with a known last prompt, the generated script's
  header shows generation time, branch, and last-prompt snippet 100% of the time.
- **SC-002**: The generated script remains valid and runnable in 100% of cases, with or without the
  optional header lines present.
- **SC-003**: A new user can install the plugin from the public repo using the two documented commands,
  with zero manual file edits and zero absolute paths.
- **SC-004**: After a marketplace install, ending a session produces `resume_last_session.sh` without
  any further configuration.
- **SC-005**: Every push triggers the test pipeline, and a deliberately broken test causes the pipeline
  to report failure.
- **SC-006**: A first-time visitor can identify what the project does and that its build is passing
  within seconds of opening the README, via badges and the animated demo.

## Assumptions

- The existing v0.1 behaviour and its test suite remain the baseline; v0.2 extends, never regresses it.
- The session transcript exposes the user's last typed prompt in a retrievable form; if it does not in
  a given environment, the snippet is simply omitted (graceful degradation, per the simplicity ethos).
- Optional niceties (e.g., the last-prompt snippet) may depend on tooling that isn't guaranteed
  everywhere; the core resume flow must never depend on such tooling.
- The repository is public and hosted on the platform used for both distribution and CI.
- "Animated demonstration" means a self-contained visual that renders in the README without requiring
  the viewer to install anything.
