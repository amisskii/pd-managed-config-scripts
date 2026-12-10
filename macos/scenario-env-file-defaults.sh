#!/usr/bin/env bash
# Scenario: Declarative env: / file: configuration defaults (PR #18797, issue #18788)
# Sheet row: "Support env: or file: configuration defaults"
#
# Extensions can declare a property default as "env:VAR", "file:PATH" or an ordered list of both.
# Podman Desktop resolves it once, at registration: the first set environment variable or the
# first existing file (as its expanded path) wins; nothing resolved leaves the field empty.
# No bundled extension uses this yet, so this script creates a small test extension, loads it
# as a development folder, and adds a managed default for one key to check precedence.
#
#   pdtest.envFirst      ["env:PDTEST_MC_VALUE", "file:~/.pdtest-mc/creds.json"]   -> env value
#   pdtest.fileFallback  ["env:PDTEST_MC_UNSET", "file:~/.pdtest-mc/creds.json"]  -> file path
#   pdtest.varExpansion  "file:$PDTEST_MC_DIR/creds.json" (single-string form)    -> expanded path
#   pdtest.unresolved    ["env:PDTEST_MC_UNSET", "file:~/.pdtest-mc/missing.json"] -> empty
#   pdtest.managed       "env:PDTEST_MC_VALUE" + a locked default-settings.json value -> managed value
#
# Usage: sudo ./scenario-env-file-defaults.sh [community|redhat]

. "$(dirname "$0")/lib/common.sh"
pd_init "$@"
pd_reset_config_files

EXT_DIR="$REAL_HOME/.pdtest-mc/extension"
CREDS_FILE="$REAL_HOME/.pdtest-mc/creds.json"

pd_write "$CREDS_FILE" <<'EOF'
{ "note": "dummy file used only to test file: defaults" }
EOF

pd_write "$EXT_DIR/package.json" <<'EOF'
{
  "name": "pdtest-env-file-defaults",
  "displayName": "PD test: env/file defaults",
  "description": "Test extension for declarative env: and file: configuration defaults",
  "version": "0.0.1",
  "publisher": "pdtest",
  "license": "Apache-2.0",
  "engines": { "podman-desktop": ">=1.0.0" },
  "main": "./index.js",
  "contributes": {
    "configuration": {
      "title": "PD test env/file defaults",
      "properties": {
        "pdtest.envFirst": {
          "type": "string",
          "description": "env: wins over file: (expect the PDTEST_MC_VALUE value)",
          "default": ["env:PDTEST_MC_VALUE", "file:~/.pdtest-mc/creds.json"]
        },
        "pdtest.fileFallback": {
          "type": "string",
          "format": "file",
          "description": "unset env: falls back to file: (expect the expanded creds.json path)",
          "default": ["env:PDTEST_MC_UNSET", "file:~/.pdtest-mc/creds.json"]
        },
        "pdtest.varExpansion": {
          "type": "string",
          "format": "file",
          "description": "single-string file: with $VAR expansion (expect the expanded creds.json path)",
          "default": "file:$PDTEST_MC_DIR/creds.json"
        },
        "pdtest.unresolved": {
          "type": "string",
          "description": "nothing resolves (expect an empty field)",
          "default": ["env:PDTEST_MC_UNSET", "file:~/.pdtest-mc/missing.json"]
        },
        "pdtest.managed": {
          "type": "string",
          "description": "managed default wins over the env: default (expect managed-value)",
          "default": "env:PDTEST_MC_VALUE"
        }
      }
    }
  }
}
EOF

pd_write "$EXT_DIR/index.js" <<'EOF'
'use strict';
exports.activate = async () => {};
exports.deactivate = async () => {};
EOF

pd_write "$USER_SETTINGS_FILE" <<EOF
{
  "extensions.developmentMode": true,
  "extensions.developmentExtensionsFolders": ["${EXT_DIR#"$TEST_ROOT"}"]
}
EOF

pd_write "$DEFAULT_SETTINGS_FILE" <<'EOF'
{
  "pdtest.managed": "managed-value"
}
EOF

pd_write "$LOCKED_FILE" <<'EOF'
{
  "locked": ["pdtest.managed"]
}
EOF

pd_validate "$CREDS_FILE" "$EXT_DIR/package.json" "$USER_SETTINGS_FILE" "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"
pd_fix_ownership
if [ -n "${SUDO_USER:-}" ] && [ -z "$TEST_ROOT" ]; then
  chown -R "$SUDO_USER" "$REAL_HOME/.pdtest-mc"
fi
pd_print_files "$CREDS_FILE" "$EXT_DIR" "$USER_SETTINGS_FILE" "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"

APP_BUNDLE="/Applications/$APP_NAME.app"
cat <<EOF
Start the app WITHOUT sudo, from Terminal, so it gets the test environment variables.
(An app started from the Dock or Finder does not see shell variables.)

  open -n -a "$APP_BUNDLE" --env PDTEST_MC_VALUE=from-env --env PDTEST_MC_DIR="${REAL_HOME#"$TEST_ROOT"}/.pdtest-mc"

Verify:
  Extensions > Local extensions - "PD test: env/file defaults" is listed and active
  Settings > Preferences > "PD test env/file defaults":
    envFirst      - from-env
    fileFallback  - ${CREDS_FILE#"$TEST_ROOT"}
    varExpansion  - ${CREDS_FILE#"$TEST_ROOT"}
    unresolved    - empty
    managed       - managed-value, managed label, read-only (locked managed value beats the
                    declarative default)
Negative check: quit, run this script again (clean config), then start the app from the
Dock (no variables): envFirst falls back to the creds.json path and varExpansion is empty.
EOF
