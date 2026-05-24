#!/bin/sh
# generate-resume.sh — Claude Code SessionEnd hook (resumeasy plugin).
#
# Reads the SessionEnd JSON payload from stdin, and writes a self-destructing
# resume_last_session.sh into the session's working directory. Running that
# script resumes the most recent session and then deletes itself on success.
set -eu

# Read the entire stdin payload.
payload=$(cat)

# Extract a JSON string field by key using POSIX grep/sed (no jq dependency).
# Prints the value (possibly empty) of the first matching "key":"value" pair.
json_string_field() {
  printf '%s' "$payload" \
    | grep -oE "\"$1\"[[:space:]]*:[[:space:]]*\"[^\"]*\"" \
    | head -n 1 \
    | sed -E "s/^\"$1\"[[:space:]]*:[[:space:]]*\"([^\"]*)\".*/\1/"
}

session_id=$(json_string_field "session_id")
cwd=$(json_string_field "cwd")
transcript_path=$(json_string_field "transcript_path")

# Only proceed with a UUID-like session id (hex digits and hyphens). Anything
# else — including an empty id — means "no usable session", so write nothing
# rather than a broken or unsafe script. (FR-008, FR-009)
case "$session_id" in
  "" | *[!A-Fa-f0-9-]*)
    exit 0
    ;;
esac

# Resolve the target directory; fall back to the current working directory.
target_dir=${cwd:-$(pwd)}
[ -d "$target_dir" ] || target_dir=$(pwd)
script_path="$target_dir/resume_last_session.sh"

# --- Context for whoever reads the script (all best-effort, never fatal) ---
generated_at=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo "")

# Git branch of the target directory, if it is a repo.
branch=""
if command -v git >/dev/null 2>&1; then
  branch=$(git -C "$target_dir" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")
fi

# Last typed prompt, pulled from the transcript's "last-prompt" entry. This is
# the one optional nicety that prefers jq; without jq it is simply omitted.
last_prompt=""
if [ -n "$transcript_path" ] && [ -f "$transcript_path" ] && command -v jq >/dev/null 2>&1; then
  last_prompt=$(jq -rs '[.[] | select(.type=="last-prompt")] | last | .lastPrompt // empty' "$transcript_path" 2>/dev/null || echo "")
fi

# Collapse to a single short line. printf arguments are never evaluated as
# shell, so this is purely about keeping the comment tidy.
sanitize() { printf '%s' "$1" | tr '\n\r\t' '   ' | cut -c1-100; }
branch=$(sanitize "$branch")
last_prompt=$(sanitize "$last_prompt")

# Write the script. Dynamic values pass through printf arguments (never expanded
# as shell); the static body uses a quoted heredoc so $session_id etc. stay
# literal. Overwrites any existing script. (FR-002, FR-004, FR-007, FR-009)
{
  printf '%s\n' '#!/bin/sh'
  printf '%s\n' '# resume_last_session.sh — resumes the most recent Claude Code session, then self-destructs.'
  printf '%s\n' '# Generated automatically by the resumeasy plugin. Read it before running if you like.'
  if [ -n "$generated_at" ]; then printf '# Generated  : %s\n' "$generated_at"; fi
  if [ -n "$branch" ];       then printf '# Git branch : %s\n' "$branch"; fi
  if [ -n "$last_prompt" ];  then printf '# Last prompt: %s\n' "$last_prompt"; fi
  printf '%s\n' 'set -eu'
  printf '\n'
  printf "session_id='%s'\n" "$session_id"
  cat <<'BODY'

if claude --resume "$session_id"; then
  # Resume succeeded: remove this script so no stale pointer is left behind.
  rm -- "$0"
else
  status=$?
  echo "resume failed (exit $status); keeping $0 for retry" >&2
  exit "$status"
fi
BODY
} > "$script_path"

chmod 0755 "$script_path"
