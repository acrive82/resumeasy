#!/bin/sh
# generate-resume.test.sh — tests for the resumeasy SessionEnd hook script.
#
# Drives scripts/generate-resume.sh with synthetic SessionEnd payloads and a
# PATH-stubbed `claude` to verify generation, self-deletion, overwrite, and
# failure handling. Run: sh tests/generate-resume.test.sh
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
HOOK="$ROOT/scripts/generate-resume.sh"

fail() { echo "FAIL: $1" >&2; exit 1; }
pass() { echo "PASS: $1"; }

# Build a SessionEnd payload with a given session_id and cwd.
payload() {
  printf '{"session_id":"%s","cwd":"%s","transcript_path":"/tmp/t.jsonl","hook_event_name":"SessionEnd"}' "$1" "$2"
}

# --- US1: generated script carries a readable context header (FR-001..FR-006) ---
test_context_header() {
  dir=$(mktemp -d)
  tp="$ROOT/tests/fixtures/transcript-sample.jsonl"
  printf '{"session_id":"abc123","cwd":"%s","transcript_path":"%s"}' "$dir" "$tp" | sh "$HOOK"
  script="$dir/resume_last_session.sh"
  grep -q "^# Generated" "$script" || fail "header: missing Generated line"
  if command -v jq >/dev/null 2>&1; then
    grep -q "wire up the billing webhook" "$script" || fail "header: missing last-prompt line (jq present)"
  fi
  sh -n "$script" || fail "header: generated script has invalid syntax"
  rm -rf "$dir"
  pass "context header (Generated + last-prompt) present, script valid"
}

# --- US1: branch line is omitted gracefully when the dir is not a git repo ---
test_header_no_branch_outside_git() {
  dir=$(mktemp -d)   # mktemp dirs are not git repos
  payload "abc123" "$dir" | sh "$HOOK"
  script="$dir/resume_last_session.sh"
  grep -q "^# Git branch" "$script" && fail "header: branch line present in non-git dir"
  sh -n "$script" || fail "header: script invalid without branch line"
  rm -rf "$dir"
  pass "branch line omitted (no error) outside a git repo"
}

# Write a `claude` stub on PATH that exits with a given code.
with_claude_stub() {
  cat > "$2/claude" <<STUB
#!/bin/sh
exit $1
STUB
  chmod 0755 "$2/claude"
}

# --- US1: script is created with the correct, safe command ---
test_us1_generated() {
  dir=$(mktemp -d)
  payload "9ff8d5dd-f2b2-460f-b33b-b9dd680d4d5c" "$dir" | sh "$HOOK"
  script="$dir/resume_last_session.sh"
  [ -f "$script" ] || fail "US1: script not created"
  [ -x "$script" ] || fail "US1: script not executable"
  grep -q "claude --resume" "$script" || fail "US1: missing resume command"
  grep -q "9ff8d5dd-f2b2-460f-b33b-b9dd680d4d5c" "$script" || fail "US1: missing session id"
  rm -rf "$dir"
  pass "US1 generates an executable script with the correct command"
}

# --- US1: invalid or missing session id => no script (FR-008/FR-009) ---
test_us1_no_script_for_bad_id() {
  dir=$(mktemp -d)
  payload 'bad; rm -rf /' "$dir" | sh "$HOOK"
  [ -f "$dir/resume_last_session.sh" ] && fail "US1: script created for invalid id"
  printf '{"cwd":"%s"}' "$dir" | sh "$HOOK"
  [ -f "$dir/resume_last_session.sh" ] && fail "US1: script created with no id"
  rm -rf "$dir"
  pass "US1 writes no script for invalid/missing session id"
}

# --- US2: self-delete after a successful resume ---
test_us2_self_delete() {
  dir=$(mktemp -d); bin=$(mktemp -d)
  payload "abc123" "$dir" | sh "$HOOK"
  with_claude_stub 0 "$bin"
  ( PATH="$bin:$PATH"; export PATH; sh "$dir/resume_last_session.sh" )
  [ -f "$dir/resume_last_session.sh" ] && fail "US2: script not self-deleted on success"
  rm -rf "$dir" "$bin"
  pass "US2 self-deletes on successful resume"
}

# --- US2: each session end overwrites with the newest id ---
test_us2_overwrite() {
  dir=$(mktemp -d)
  payload "aaaa" "$dir" | sh "$HOOK"
  payload "bbbb" "$dir" | sh "$HOOK"
  grep -q "bbbb" "$dir/resume_last_session.sh" || fail "US2: not overwritten with newest id"
  grep -q "aaaa" "$dir/resume_last_session.sh" && fail "US2: stale id remains"
  rm -rf "$dir"
  pass "US2 overwrites with the newest session id"
}

# --- US3: failed resume keeps the script and propagates the exit code ---
test_us3_failure_keeps_script() {
  dir=$(mktemp -d); bin=$(mktemp -d)
  payload "abc123" "$dir" | sh "$HOOK"
  with_claude_stub 7 "$bin"
  rc=0
  ( PATH="$bin:$PATH"; export PATH; sh "$dir/resume_last_session.sh" ) || rc=$?
  [ "$rc" -eq 7 ] || fail "US3: expected exit 7, got $rc"
  [ -f "$dir/resume_last_session.sh" ] || fail "US3: script deleted on failure"
  rm -rf "$dir" "$bin"
  pass "US3 keeps script and propagates exit code on failure"
}

test_us1_generated
test_us1_no_script_for_bad_id
test_context_header
test_header_no_branch_outside_git
test_us2_self_delete
test_us2_overwrite
test_us3_failure_keeps_script

echo "All tests passed."
