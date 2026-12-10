#!/usr/bin/env bash
# Scenario: Disable Extension Catalog (PR #16425)
# Sheet row: "Disable extension catalog"
# Sets extensions.catalog.enabled to false so the extension catalog
# is hidden from Extensions, Settings, Authentication, and Kubernetes pages.
#
# Usage: sudo ./scenario-disable-extension-catalog.sh [community|redhat]

. "$(dirname "$0")/lib/common.sh"
pd_init "$@"
pd_reset_config_files

pd_write "$DEFAULT_SETTINGS_FILE" <<'EOF'
{
  "extensions.catalog.enabled": false
}
EOF

pd_write "$LOCKED_FILE" <<'EOF'
{
  "locked": ["extensions.catalog.enabled"]
}
EOF

pd_validate "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"
pd_fix_ownership
pd_print_files "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"

cat <<'EOF'
Verify:
  Extensions page        - only "Installed" (and "Local extensions") tabs; no "Catalog" tab
  Settings > Authentication, Settings > Kubernetes, Kubernetes empty states
                         - no catalog suggestions or "install from catalog" links
  Dashboard              - no extension recommendation/catalog cards
The installed extensions keep working.
EOF
