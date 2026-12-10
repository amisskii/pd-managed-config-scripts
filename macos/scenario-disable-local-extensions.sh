#!/usr/bin/env bash
# Scenario: Disable Local Extensions (PR #16457)
# Sheet row: "Disable local extensions"
# Sets extensions.localExtensions.enabled to false so the
# "Local Extensions" tab is hidden in the Extensions section.
#
# Usage: sudo ./scenario-disable-local-extensions.sh [community|redhat]

. "$(dirname "$0")/lib/common.sh"
pd_init "$@"
pd_reset_config_files

pd_write "$DEFAULT_SETTINGS_FILE" <<'EOF'
{
  "extensions.localExtensions.enabled": false
}
EOF

pd_write "$LOCKED_FILE" <<'EOF'
{
  "locked": ["extensions.localExtensions.enabled"]
}
EOF

pd_validate "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"
pd_fix_ownership
pd_print_files "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"

cat <<'EOF'
Verify on the Extensions page:
  - Tabs are "Installed" and "Catalog" only; "Local extensions" is not rendered
  - "Install custom..." is still shown (it has its own setting)
Negative check: run cleanup.sh, start again, and the "Local extensions" tab is back.
EOF
