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

# Overwrite any existing script so only the newest session is referenced. (FR-007)
# The session id is interpolated as a single-quoted literal; it has already been
# validated against a safe charset above. (FR-009)
cat > "$script_path" <<EOF
#!/bin/sh
# resume_last_session.sh — resumes the most recent Claude Code session, then self-destructs.
# Generated automatically by the resumeasy plugin. Read it before running if you like.
set -eu

session_id='$session_id'

if claude --resume "\$session_id"; then
  # Resume succeeded: remove this script so no stale pointer is left behind.
  rm -- "\$0"
else
  status=\$?
  echo "resume failed (exit \$status); keeping \$0 for retry" >&2
  exit "\$status"
fi
EOF

chmod 0755 "$script_path"
