# Contract: Marketplace Distribution

**Direction**: repository → Claude Code plugin system → end user.

## `.claude-plugin/marketplace.json`

```json
{
  "name": "resumeasy",
  "owner": { "name": "Luigi Candita" },
  "plugins": [
    {
      "name": "resumeasy",
      "source": "./",
      "description": "On session end, generates a self-destructing resume_last_session.sh that resumes the last Claude Code session."
    }
  ]
}
```

## Rules

- Lives at `.claude-plugin/marketplace.json`, beside the existing `plugin.json`.
- `name` (marketplace) is the suffix users type on install: `…@resumeasy`.
- `plugins[0].name` MUST equal the plugin name in `.claude-plugin/plugin.json` (`resumeasy`).
- `plugins[0].source` is `"./"` — the plugin is this repository's root.
- MUST pass `claude plugin validate .` (which validates the marketplace and cross-checks the plugin).

## End-user install contract

```sh
claude plugin marketplace add acrive82/resumeasy
claude plugin install resumeasy@resumeasy
```

## Guarantees

- After install, the plugin appears in `claude plugin list`.
- The shipped `hooks/hooks.json` references `${CLAUDE_PLUGIN_ROOT}/scripts/generate-resume.sh`, which
  the platform resolves to the installed location — **no absolute path** in any user configuration
  (FR-009).
- Ending a session after install produces `resume_last_session.sh` (FR-008/SC-004).

## Test hooks

- `claude plugin validate .` exits success.
- (Manual / documented) install from the public repo on a clean profile, then end a session and confirm
  the script is generated with no absolute paths configured.
