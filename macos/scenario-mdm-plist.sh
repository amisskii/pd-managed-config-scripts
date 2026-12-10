#!/usr/bin/env bash
# Scenario: macOS MDM / plist managed preferences (PR #20023, issues #19487, #19757)
# Sheet row: "macOS MDM / plist managed preferences"
# Docs: https://podman-desktop.io/docs/configuration/managed-configuration-macos
#
# Podman Desktop reads two plists named after the app ID at startup:
#   device: /Library/Managed Preferences/<appId>.plist             defaults + "locked" array
#   user:   /Library/Managed Preferences/<user>/<appId>.plist      user values, cannot lock
# The Red Hat build uses com.redhat.PodmanDesktop, the community build io.podman_desktop.PodmanDesktop.
#
# This scenario also writes default-settings.json and locked.json to check how the plists
# and the JSON files combine:
#   preferences.ExitOnClose  device false + locked;  user plist true    -> false, managed
#   preferences.appearance   device dark (unlocked); user plist light   -> light, editable,
#                            user settings.json dark                       back to light at restart
#   telemetry.enabled        JSON default true + locked.json;            -> false, managed
#                            device plist false                            (plist value wins)
#   tasks.Toast              locked only in locked.json, JSON default    -> false, managed
#                            false; device "locked" array does not list it  (JSON lock kept)
#   preferences.zoomLevel    user plist "locked" array lists it          -> 0.5 from user plist,
#                            (user locks have no effect)                     still editable
#
# WARNING: /Library/Managed Preferences belongs to the MDM client. On an MDM-enrolled Mac the
# next policy refresh may remove files it did not deliver; on such a Mac rather deliver the plist
# through the MDM console. The script never overwrites an existing plist, and cleanup.sh removes
# only the plists this script created.
#
# Usage: sudo ./scenario-mdm-plist.sh [community|redhat]

. "$(dirname "$0")/lib/common.sh"
pd_init "$@"

for plist in "$DEVICE_PLIST" "$USER_PLIST"; do
  if [ -e "$plist" ] && ! grep -Fxq "$plist" "$CREATED_LIST" 2>/dev/null; then
    echo "Stop: $plist already exists and was not created by these scripts (a real policy)." >&2
    exit 1
  fi
done

pd_reset_config_files

pd_write "$USER_SETTINGS_FILE" <<'EOF'
{
  "preferences.appearance": "dark"
}
EOF

pd_write "$DEFAULT_SETTINGS_FILE" <<'EOF'
{
  "telemetry.enabled": true,
  "tasks.Toast": false
}
EOF

pd_write "$LOCKED_FILE" <<'EOF'
{
  "locked": ["telemetry.enabled", "tasks.Toast"]
}
EOF

pd_write "$DEVICE_PLIST" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
  <dict>
    <key>preferences.ExitOnClose</key>
    <false/>
    <key>preferences.appearance</key>
    <string>dark</string>
    <key>telemetry.enabled</key>
    <false/>
    <key>locked</key>
    <array>
      <string>preferences.ExitOnClose</string>
    </array>
  </dict>
</plist>
EOF

pd_write "$USER_PLIST" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
  <dict>
    <key>preferences.appearance</key>
    <string>light</string>
    <key>preferences.ExitOnClose</key>
    <true/>
    <key>preferences.zoomLevel</key>
    <real>0.5</real>
    <key>locked</key>
    <array>
      <string>preferences.zoomLevel</string>
    </array>
  </dict>
</plist>
EOF

pd_validate "$USER_SETTINGS_FILE" "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE" "$DEVICE_PLIST" "$USER_PLIST"
if [ -z "$TEST_ROOT" ]; then
  chown root:wheel "$DEVICE_PLIST" "$USER_PLIST"
  chmod 644 "$DEVICE_PLIST" "$USER_PLIST"
fi
pd_fix_ownership
pd_print_files "$USER_SETTINGS_FILE" "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE" "$DEVICE_PLIST" "$USER_PLIST"

cat <<EOF
Verify:
  Logs                     - "[Managed-by]: Loaded managed preferences from: ..." for both plists
  Settings > Preferences
    Exit On Close          - off, managed label, disabled (device lock beats the user plist true)
    Appearance             - light, editable (user plist beats settings.json dark and device dark)
    Telemetry              - off, managed (device plist value beats the locked JSON default true)
    Toast                  - off, managed (lock from locked.json kept although the device
                             "locked" array does not list it)
    Zoom level             - 0.5, editable, no managed label (per-user locks are ignored)
  Change Appearance to dark, quit, start again: it is light again (user plist re-applied).
  Run cleanup.sh, start again: Exit On Close, Telemetry and Toast are editable again.
EOF
