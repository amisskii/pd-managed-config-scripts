#!/usr/bin/env bash
# Scenario: Combined Managed Configuration (scenario-x-combined)
# Sheet row: "Combined testing scenario"
# Sets up user settings, managed defaults, and locked settings to test
# multiple properties with different override/lock combinations.
#
# Properties tested:
#   preferences.appearance         - user only
#   feedback.dialog                - user + default
#   tasks.Toast                    - user + locked
#   terminal.integrated.lineHeight - locked only
#   preferences.zoomLevel          - default only
#   preferences.ExitOnClose        - default + locked
#
# Usage: sudo ./scenario-combined.sh [community|redhat]

. "$(dirname "$0")/lib/common.sh"
pd_init "$@"
pd_reset_config_files

pd_write "$USER_SETTINGS_FILE" <<'EOF'
{
  "preferences.appearance": "system",
  "feedback.dialog": false,
  "tasks.Toast": true
}
EOF

pd_write "$DEFAULT_SETTINGS_FILE" <<'EOF'
{
  "feedback.dialog": true,
  "preferences.zoomLevel": 0.5,
  "preferences.ExitOnClose": false
}
EOF

pd_write "$LOCKED_FILE" <<'EOF'
{
  "locked": [
    "terminal.integrated.lineHeight",
    "tasks.Toast",
    "preferences.ExitOnClose"
  ]
}
EOF

pd_validate "$USER_SETTINGS_FILE" "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"
pd_fix_ownership
pd_print_files "$USER_SETTINGS_FILE" "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"

cat <<'EOF'
Verify in Settings > Preferences:
  Appearance (user only)            - "system", editable, can be reset
  Feedback Dialog (user + default)  - off: the user value (false) wins over the default (true);
                                      reset sets it to on (the managed default)
  Toast (user + locked)             - on, shows the managed label, toggle disabled, no reset button
  Terminal line height (locked only)- managed label; value is the built-in default (1) because
                                      no managed value exists for it
  Zoom level (default only)         - 0.5, editable, no managed label
  Exit On Close (default + locked)  - off, managed label, toggle disabled
Also check settings.json after startup: zoomLevel 0.5 is copied there once (a default that
differs from the built-in default); locked keys are never written there.
EOF
