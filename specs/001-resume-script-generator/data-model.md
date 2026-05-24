# Phase 1 Data Model: Resume Script Generator

This feature has no database. The "data" is a transient input payload and one generated file.

## Entity: SessionEnd Input Payload (consumed)

The JSON object Claude Code writes to the hook's stdin when a session ends.

| Field | Type | Used? | Notes |
|-------|------|-------|-------|
| `session_id` | string | **Yes** | Resume target; validated against UUID-like charset before use |
| `cwd` | string | **Yes** | Directory where `resume_last_session.sh` is written |
| `transcript_path` | string | No | Present but unused |
| `hook_event_name` | string | No | Expected value `"SessionEnd"`; present but unused |
| `reason` | string | No | E.g. `logout` / `other` / `prompt_input_exit`; not branched on in v1 |

**Validation rules**:

- `session_id` MUST match `^[A-Fa-f0-9-]+$` (hex digits and hyphens). If absent or non-matching,
  the hook writes **no** script and exits 0 (FR-008).
- `cwd` MUST be a non-empty, writable directory path. If absent, fall back to the process working
  directory.

## Entity: Resume Script (`resume_last_session.sh`) (produced)

The single generated artifact.

| Property | Value |
|----------|-------|
| Path | `<cwd>/resume_last_session.sh` |
| Permissions | Executable (`0755`) |
| Content | Human-readable POSIX shell that runs `claude --resume '<session_id>'` |
| Lifecycle | Overwritten on each session end; deletes itself after a successful resume |

**State transitions**:

```text
(no file)
   │  session ends with valid session_id
   ▼
[script present, points at latest session]
   │  user runs script
   ├── resume succeeds (exit 0) ──▶ script removes itself ──▶ (no file)
   └── resume fails (exit ≠ 0) ───▶ script remains ──▶ [script present] (retry)

[script present] + new session ends ──▶ script overwritten with newest session_id
```

**Invariants**:

- At most one `resume_last_session.sh` exists at any time (SC-004).
- When present, it always references the most recently ended session.
- No persistent files other than this script are created by the plugin (FR-010).
