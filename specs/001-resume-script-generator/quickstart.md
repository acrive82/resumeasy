# Quickstart: Resume Script Generator

## What it does

Install this plugin and Claude Code will, every time a session ends, drop a
`resume_last_session.sh` into your working directory. Run it to jump back into your last session;
it deletes itself once the resume succeeds.

## Install (local development)

1. Ensure the plugin layout exists at the repo root:
   - `.claude-plugin/plugin.json`
   - `hooks/hooks.json`
   - `scripts/generate-resume.sh` (executable)
2. Add the plugin to Claude Code (via your plugin marketplace/local plugin path per the
   [Plugins docs](https://code.claude.com/docs/en/plugins.md)).
3. Confirm the `SessionEnd` hook is registered (e.g., `/hooks` or settings inspection).

## Use it

1. Work in a Claude Code session as usual.
2. End the session (quit/exit).
3. Look in your working directory — `resume_last_session.sh` is there:
   ```sh
   cat resume_last_session.sh    # see the exact command it will run
   ```
4. Resume:
   ```sh
   ./resume_last_session.sh
   ```
5. After the resumed session ends successfully, the file is gone. If the resume fails, the file
   stays so you can retry.

## Verify (maps to spec scenarios)

| Check | Expected | Spec |
|-------|----------|------|
| File appears after a session ends | `resume_last_session.sh` present in `cwd` | SC-001 |
| File runs and resumes the right session | previous session restored | US1 / SC-002 |
| File self-deletes after success | file absent after resume | US2 / SC-003 |
| Only one file, newest session | a new session end overwrites it | SC-004 |
| Failed resume keeps the file | file still present, non-zero exit | US3 / SC-005 |
| No usable session id | no file written | FR-008 |

## Run the tests

```sh
sh tests/generate-resume.test.sh
```

The test feeds `tests/fixtures/session-end-input.json` to `scripts/generate-resume.sh` and asserts
the generated script's content, the success/self-delete path, the failure/keep path, and the
no-id no-op.
