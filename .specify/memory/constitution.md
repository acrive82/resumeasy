<!--
Sync Impact Report
==================
Version change: (template) → 1.0.0
Bump rationale: Initial ratification of the project constitution (first concrete version).

Modified principles:
  - [PRINCIPLE_1_NAME] → I. Radical Simplicity (NON-NEGOTIABLE)
  - [PRINCIPLE_2_NAME] → II. Single Responsibility
  - [PRINCIPLE_3_NAME] → III. Self-Cleaning Artifacts (NON-NEGOTIABLE)
  - [PRINCIPLE_4_NAME] → IV. Safe & Portable Shell
  - [PRINCIPLE_5_NAME] → V. User Transparency

Added sections:
  - Technical Constraints (was [SECTION_2_NAME])
  - Development Workflow (was [SECTION_3_NAME])

Removed sections: none

Templates requiring updates:
  - ✅ .specify/templates/plan-template.md (references constitution generically; no change needed)
  - ✅ .specify/templates/spec-template.md (no principle references; no change needed)
  - ✅ .specify/templates/tasks-template.md (no principle references; no change needed)

Follow-up TODOs: none
-->

# resumeasy Constitution

## Core Principles

### I. Radical Simplicity (NON-NEGOTIABLE)

This project is deliberately small. Every addition MUST justify its existence against
the single user-facing goal: regenerate a session resume command after a session ends.
Features, configuration options, abstractions, and dependencies that are not strictly
required to achieve that goal MUST be rejected. When two solutions work, the one with
less code, fewer files, and fewer moving parts wins.

Rationale: The tool's value is its triviality. Complexity is the most likely way to
break it and the least defensible cost.

### II. Single Responsibility

The plugin does exactly one job: capture the resume command/session identifier at the
end of a Claude session and write it into `resume_last_session.sh`. It MUST NOT take on
adjacent responsibilities (session management, history browsing, multi-session tracking,
analytics). Anything beyond "generate the resume script" belongs in a separate tool.

Rationale: A tool that does one thing predictably is easier to trust, test, and reason
about than one that grows feature creep.

### III. Self-Cleaning Artifacts (NON-NEGOTIABLE)

The generated `resume_last_session.sh` MUST remove itself once it has performed the
resume, so no stale resume script is ever left behind. Each new session end overwrites
the script with the current session's command. The repository and the user's working
directory MUST NOT accumulate leftover artifacts from this plugin.

Rationale: A resume script pointing at an old or already-resumed session is misleading
and dangerous; self-deletion guarantees the script always reflects the latest intent.

### IV. Safe & Portable Shell

The generated script MUST be valid, portable shell that runs under a standard POSIX
`sh`/`bash`. All interpolated values (session IDs, paths) MUST be properly quoted to
prevent word-splitting and injection. The script MUST fail loudly and exit non-zero if
the resume command itself fails, and MUST NOT delete itself when the resume did not run.

Rationale: A resume script that silently corrupts or runs unintended commands defeats
the convenience it promises.

### V. User Transparency

The plugin's behavior MUST be obvious to the user. The generated script SHOULD be
human-readable and contain the exact command it will run. The plugin MUST NOT perform
hidden side effects beyond writing and (on success) deleting the single resume script.

Rationale: Users run a generated shell script on their own machine; they MUST be able to
read and trust exactly what it does before executing it.

## Technical Constraints

- The plugin targets the Claude CLI session lifecycle (e.g., a session-stop hook) and
  produces the command form `claude --resume <session-id>`.
- Implementation SHOULD rely only on shell and the tooling already present in a Claude
  Code environment. Adding runtime dependencies requires explicit justification under
  Principle I.
- The single generated artifact is `resume_last_session.sh`, written to the project
  working directory. No other persistent files are introduced by the plugin.
- The script MUST be executable and self-contained (no companion files required to run).

## Development Workflow

- Changes MUST be reviewable against the principles above; a change that adds complexity
  MUST document why under Principle I or be rejected.
- Manual verification of the core loop is required for any change touching script
  generation: end a session, confirm `resume_last_session.sh` is created with the correct
  command, run it, confirm the session resumes, and confirm the script deletes itself.
- Quoting and self-deletion logic (Principles III and IV) MUST be re-verified whenever
  the generated script template changes.

## Governance

This constitution supersedes other process preferences for this project. Amendments MUST
be recorded in this file with a version bump and an updated Sync Impact Report.

Versioning follows semantic versioning of governance:
- MAJOR: removal or incompatible redefinition of a principle or governance rule.
- MINOR: a new principle or section, or materially expanded guidance.
- PATCH: clarifications and wording fixes with no change in meaning.

All changes to plugin behavior MUST be checked for compliance with the principles above
before being committed. Where a deviation is unavoidable, it MUST be justified in the
change description and, if recurring, promoted into an explicit amendment.

**Version**: 1.0.0 | **Ratified**: 2026-05-24 | **Last Amended**: 2026-05-24
