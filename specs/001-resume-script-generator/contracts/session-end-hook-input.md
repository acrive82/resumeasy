# Contract: SessionEnd Hook Input (consumed)

**Direction**: Claude Code → plugin hook script (`scripts/generate-resume.sh`)
**Transport**: JSON object on **stdin**, single read.

## Input shape

```json
{
  "session_id": "9ff8d5dd-f2b2-460f-b33b-b9dd680d4d5c",
  "transcript_path": "/Users/x/.claude/.../transcript.jsonl",
  "cwd": "/Users/x/Work/project",
  "hook_event_name": "SessionEnd",
  "reason": "prompt_input_exit"
}
```

## Fields the hook depends on

| Field | Required by hook | Behavior if missing/invalid |
|-------|------------------|-----------------------------|
| `session_id` | Yes | Must match `^[A-Fa-f0-9-]+$`. If absent or non-matching → write no script, exit 0. |
| `cwd` | Preferred | If absent/empty → fall back to the current process working directory. |

All other fields (`transcript_path`, `hook_event_name`, `reason`) are ignored in v1.

## Hook registration (`hooks/hooks.json`)

```json
{
  "hooks": {
    "SessionEnd": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "${CLAUDE_PLUGIN_ROOT}/scripts/generate-resume.sh",
            "timeout": 10
          }
        ]
      }
    ]
  }
}
```

## Hook output contract

- Exit code `0` in all normal cases (including the "no usable session id" no-op).
- The hook MUST NOT write to stdout/stderr in a way that disrupts the CLI; diagnostic output, if
  any, goes to stderr only.
- Side effect: at most one file written — `<cwd>/resume_last_session.sh`.
