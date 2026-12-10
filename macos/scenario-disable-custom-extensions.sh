#!/usr/bin/env bash
# Scenario: Disable Custom Extensions (PR #16296, e2e PR #17318)
# Sheet row: "Disable custom extensions"
# Sets extensions.customExtensions.enabled to false so users cannot install an
# extension from an OCI image ("Install custom..." button).
#
# Usage: sudo ./scenario-disable-custom-extensions.sh [community|redhat]

. "$(dirname "$0")/lib/common.sh"
pd_init "$@"
pd_reset_config_files

pd_write "$DEFAULT_SETTINGS_FILE" <<'EOF'
{
  "extensions.customExtensions.enabled": false
}
EOF

pd_write "$LOCKED_FILE" <<'EOF'
{
  "locked": ["extensions.customExtensions.enabled"]
}
EOF

pd_validate "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"
pd_fix_ownership
pd_print_files "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"

cat <<'EOF'
Verify on the Extensions page:
  - The "Install custom..." button is not rendered
  - The "Catalog" and "Local extensions" tabs are still there (separate settings)
  - Catalog extensions can still be installed
Negative check: put "extensions.customExtensions.enabled": true in the user settings.json
and restart; the button stays hidden because the key is locked.
EOF
