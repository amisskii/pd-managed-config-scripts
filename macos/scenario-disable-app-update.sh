#!/usr/bin/env bash
# Scenario: Disable App Update (PR #17682, closes #16483)
# Sheet row: "Disable in-app updates" (preferences.update.appUpdate)
# Sets preferences.update.appUpdate to false so Podman Desktop does not
# check for application updates on startup or present update prompts.
#
# Usage: sudo ./scenario-disable-app-update.sh [community|redhat]

. "$(dirname "$0")/lib/common.sh"
pd_init "$@"
pd_reset_config_files

pd_write "$DEFAULT_SETTINGS_FILE" <<'EOF'
{
  "preferences.update.appUpdate": false
}
EOF

pd_write "$LOCKED_FILE" <<'EOF'
{
  "locked": ["preferences.update.appUpdate"]
}
EOF

pd_validate "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"
pd_fix_ownership
pd_print_files "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"

cat <<'EOF'
Verify:
  - No "update available" prompt or notification after startup
  - Settings > Preferences > Update: the app update toggle is off, managed, disabled
  - The version in the status bar does not offer an update
  - Logs: no update check is logged at startup
EOF
