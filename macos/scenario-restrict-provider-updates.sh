#!/usr/bin/env bash
# Scenario: Restrict Provider Updates (PR #17878, closes #17877, #16484)
# Sheet row: "Disable providers update option". The sheet names the key
# providers.disableUpdate; that key does not exist in current builds. It was
# replaced by the providers.allowUpdate allow-list used here.
#
# providers.allowUpdate lists the extension IDs that may register provider engine updates.
# Default is ["*"] (allow all); [] blocks all; ["podman-desktop.podman"] allows only Podman.
#
# Usage: sudo ./scenario-restrict-provider-updates.sh [community|redhat] [none|podman]
#   none   (default) block every provider update
#   podman allow only the Podman extension

. "$(dirname "$0")/lib/common.sh"
pd_init "${1:-}"
MODE="${2:-none}"
case "$MODE" in
  none) ALLOW='[]' ;;
  podman) ALLOW='["podman-desktop.podman"]' ;;
  *) echo "Unknown mode '$MODE'. Use 'none' or 'podman'." >&2; exit 1 ;;
esac
pd_reset_config_files

pd_write "$DEFAULT_SETTINGS_FILE" <<EOF
{
  "providers.allowUpdate": $ALLOW
}
EOF

pd_write "$LOCKED_FILE" <<'EOF'
{
  "locked": ["providers.allowUpdate"]
}
EOF

pd_validate "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"
pd_fix_ownership
pd_print_files "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"

cat <<EOF
providers.allowUpdate = $ALLOW
Verify:
  - Settings > Resources: no update button on provider cards that are not allowed
    (mode none: no card at all; mode podman: only the Podman card may show one)
  - Logs contain: Provider update registration blocked for extension '<id>'
    by providers.allowUpdate configuration
Tip: an update only shows when one exists. To provoke one, install an older Podman or
Compose version first, as the upstream e2e test does.
EOF
