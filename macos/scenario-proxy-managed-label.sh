#!/usr/bin/env bash
# Scenario: Proxy managed configuration (Issue #15206)
# Sheet row: "Proxy now supports managed configuration"
# Locks the HTTP and HTTPS proxy, leaves the mode and the no-proxy list as plain defaults,
# and seeds user values, so each managed/unmanaged combination shows on the Proxy page.
#
#   proxy.enabled - default only (1 = Manual), user can change it
#   proxy.http    - default + locked, user value is ignored
#   proxy.https   - default + locked
#   proxy.no      - default + user value, user value wins
#
# Usage: sudo ./scenario-proxy-managed-label.sh [community|redhat]

. "$(dirname "$0")/lib/common.sh"
pd_init "$@"
pd_reset_config_files

pd_write "$USER_SETTINGS_FILE" <<'EOF'
{
  "proxy.http": "http://user-proxy.local:3128",
  "proxy.no": "user-defined-no-proxy.local"
}
EOF

pd_write "$DEFAULT_SETTINGS_FILE" <<'EOF'
{
  "proxy.enabled": 1,
  "proxy.http": "http://managed-proxy.example.com:8080",
  "proxy.https": "https://managed-proxy.example.com:8443",
  "proxy.no": "localhost,127.0.0.1,.example.com"
}
EOF

pd_write "$LOCKED_FILE" <<'EOF'
{
  "locked": ["proxy.http", "proxy.https"]
}
EOF

pd_validate "$USER_SETTINGS_FILE" "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"
pd_fix_ownership
pd_print_files "$USER_SETTINGS_FILE" "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"

cat <<'EOF'
Verify in Settings > Proxy:
  Proxy configuration dropdown - "Manual", not managed, can be changed
  Web Proxy (HTTP)             - http://managed-proxy.example.com:8080, managed label, field disabled
                                 (the user value http://user-proxy.local:3128 is ignored)
  Secure Web Proxy (HTTPS)     - https://managed-proxy.example.com:8443, managed label, field disabled
  Bypass proxy settings        - user-defined-no-proxy.local, not managed, editable
Then switch the dropdown to "Disabled" and back: the locked fields stay disabled.
Podman machine: the locked values are passed to the machine on its next start
(podman machine ssh env | grep -i proxy).
EOF
