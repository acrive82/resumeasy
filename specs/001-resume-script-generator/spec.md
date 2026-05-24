# Feature Specification: Resume Script Generator

**Feature Branch**: `001-resume-script-generator`  
**Created**: 2026-05-24  
**Status**: Draft  
**Input**: User description: "Plugin per Claude Code che, alla fine di una sessione, genera un file resume_last_session.sh contenente il comando di resume (es. claude --resume <session-id>). Eseguendo lo script si ripristina la sessione e, al termine, lo script si autodistrugge."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Resume the last session with one command (Priority: P1)

A user finishes (or interrupts) a Claude Code session. They later want to pick up exactly
where they left off, but they do not remember the session identifier. Instead of hunting
for it, they find a ready-to-run script in their working directory that resumes the most
recent session for them.

**Why this priority**: This is the entire reason the feature exists. Without it there is no
product. It delivers the core value — frictionless return to the previous session.

**Independent Test**: Start and end a session, confirm `resume_last_session.sh` appears in the
working directory, run it, and verify the correct previous session is resumed.

**Acceptance Scenarios**:

1. **Given** a Claude Code session has just ended, **When** the user looks in the working
   directory, **Then** a file named `resume_last_session.sh` exists containing the resume
   command for that session (e.g., `claude --resume <session-id>`).
2. **Given** the `resume_last_session.sh` file exists, **When** the user runs it, **Then** the
   previous session is restored.

---

### User Story 2 - No leftover scripts (Priority: P1)

After a user has used the script to resume a session, they should not be left with a stale
file that points at an already-resumed or outdated session. The script cleans itself up.

**Why this priority**: A stale resume script is misleading and could resume the wrong session.
Self-cleanup is a core correctness guarantee, not a nice-to-have.

**Independent Test**: Run `resume_last_session.sh`, let the resume complete, and confirm the
file no longer exists in the working directory.

**Acceptance Scenarios**:

1. **Given** the user has run `resume_last_session.sh` and the resume completed, **When** the
   script finishes, **Then** the script removes itself and no longer exists.
2. **Given** a new session ends after a previous resume, **When** the user looks in the working
   directory, **Then** the script reflects the newest session, not any earlier one.

---

### User Story 3 - Safe behavior when resume fails (Priority: P2)

If running the script does not successfully resume the session, the user must be able to retry
rather than lose the script.

**Why this priority**: Protects the user from losing their only pointer to the previous session
when something goes wrong, without complicating the happy path.

**Independent Test**: Simulate a failed resume (e.g., the resume command exits with an error)
and confirm the script reports the failure and remains on disk for a retry.

**Acceptance Scenarios**:

1. **Given** the resume command fails when the script runs, **When** the script finishes,
   **Then** it surfaces the failure and does NOT delete itself.

---

### Edge Cases

- **No session identifier available**: If a session ends without a usable resume identifier,
  no script is written (rather than writing a broken one).
- **Existing script present**: When a session ends and a previous `resume_last_session.sh`
  already exists, it is overwritten so the file always points at the most recent session.
- **Script run twice**: After a successful resume the script has deleted itself, so a second
  run simply finds no file — there is no double-resume of a stale session.
- **Special characters in the identifier**: The session identifier is embedded safely so it
  cannot break or alter the command that runs.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The system MUST detect when a Claude Code session ends.
- **FR-002**: On session end, the system MUST write a script named `resume_last_session.sh`
  to the user's working directory containing the command that resumes that session
  (e.g., `claude --resume <session-id>`).
- **FR-003**: The generated script MUST be directly executable by the user without manual
  editing.
- **FR-004**: The generated script MUST be human-readable so the user can see exactly which
  command it will run before executing it.
- **FR-005**: When run and the resume completes successfully, the script MUST delete itself.
- **FR-006**: When run and the resume does NOT complete successfully, the script MUST report
  the failure and MUST NOT delete itself.
- **FR-007**: When a new session ends, the system MUST overwrite any existing
  `resume_last_session.sh` so it always reflects the most recent session.
- **FR-008**: If no usable session identifier is available at session end, the system MUST NOT
  write a script (it must not produce a broken one).
- **FR-009**: The session identifier MUST be embedded in the script in a way that cannot alter
  or break the command being run.
- **FR-010**: The system MUST NOT create or leave behind any persistent files other than the
  single `resume_last_session.sh` script.

### Key Entities *(include if feature involves data)*

- **Resume script (`resume_last_session.sh`)**: The single generated artifact. Holds the
  human-readable resume command for the most recent session and the logic to remove itself
  after a successful resume.
- **Session identifier**: The value (e.g., a session ID) needed to resume the most recent
  Claude Code session; supplied by Claude Code at session end.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: After any session ends with a usable identifier, `resume_last_session.sh` is
  present in the working directory 100% of the time.
- **SC-002**: A user can resume their previous session by running a single script, without
  needing to know or look up the session identifier.
- **SC-003**: After a successful resume, the script is gone from the working directory 100% of
  the time — no stale scripts ever accumulate.
- **SC-004**: At most one `resume_last_session.sh` exists at any time, and it always points at
  the most recently ended session.
- **SC-005**: When a resume fails, the script remains available for retry 100% of the time.

## Assumptions

- The user runs Claude Code in an environment where a session-end signal is available to the
  plugin (e.g., a session-stop lifecycle hook).
- Claude Code exposes the most recent session identifier (and the resume command form) to the
  plugin at session end.
- The script is intended to be run from the same working directory in which it was generated.
- The user's environment provides a standard POSIX-compatible shell to run the generated
  script.
- Scope is limited to the single most recent session; managing or listing multiple historical
  sessions is out of scope.
