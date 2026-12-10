#!/usr/bin/env bash
# Shared helpers for the macOS managed-configuration scenario scripts.
# Source it from a scenario script:  . "$(dirname "$0")/lib/common.sh"
#
# Build selection:   first argument `community` (default) or `redhat`, or PD_BUILD=redhat
# Dry run / testing: PD_TEST_ROOT=/some/dir prefixes every system path and skips the root check,
#                    so a script can be exercised without sudo and without touching the real system.
#
# Safety: the first time a scenario touches a file that already exists (for example a real,
# administrator-deployed default-settings.json), it is copied to the backup folder. cleanup.sh
# puts every backed-up file back and deletes only the files the scenarios created.

set -euo pipefail

pd_init() {
  BUILD="${1:-${PD_BUILD:-community}}"
  TEST_ROOT="${PD_TEST_ROOT:-}"

  case "$BUILD" in
    community)
      APP_ID="io.podman_desktop.PodmanDesktop"
      APP_NAME="Podman Desktop"
      USER_CONFIG_SUBPATH="containers/podman-desktop"
      ;;
    redhat)
      APP_ID="com.redhat.PodmanDesktop"
      APP_NAME="Red Hat build of Podman Desktop"
      USER_CONFIG_SUBPATH="redhat/podman-desktop"
      ;;
    *)
      echo "Unknown build '$BUILD'. Use 'community' or 'redhat'." >&2
      exit 1
      ;;
  esac

  if [ -z "$TEST_ROOT" ] && [ "$(id -u)" -ne 0 ]; then
    echo "Run with sudo: files under /Library are writable by administrators only." >&2
    echo "  sudo $0 $BUILD" >&2
    exit 1
  fi

  # sudo resets $HOME to root's home; resolve the invoking user's home and name instead
  REAL_USER="${SUDO_USER:-$(id -un)}"
  REAL_HOME="$HOME"
  if [ -n "${SUDO_USER:-}" ]; then
    REAL_HOME=$(eval echo "~$SUDO_USER")
  fi
  REAL_HOME="$TEST_ROOT$REAL_HOME"

  MANAGED_DIR="$TEST_ROOT/Library/Application Support/$APP_ID"
  DEFAULT_SETTINGS_FILE="$MANAGED_DIR/default-settings.json"
  LOCKED_FILE="$MANAGED_DIR/locked.json"

  # macOS managed preferences (MDM), read by Podman Desktop since PR #20023
  MANAGED_PREFS_DIR="$TEST_ROOT/Library/Managed Preferences"
  DEVICE_PLIST="$MANAGED_PREFS_DIR/$APP_ID.plist"
  USER_PLIST="$MANAGED_PREFS_DIR/$REAL_USER/$APP_ID.plist"

  USER_DATA_DIR="$REAL_HOME/.local/share/$USER_CONFIG_SUBPATH"
  USER_SETTINGS_DIR="$USER_DATA_DIR/configuration"
  USER_SETTINGS_FILE="$USER_SETTINGS_DIR/settings.json"
  APP_DATA_DIR="$REAL_HOME/Library/Application Support/$APP_NAME"
  REGISTRIES_CONF="$REAL_HOME/.config/containers/registries.conf"

  # Backups of pre-existing files, and the list of files the scenarios created
  BACKUP_DIR="$TEST_ROOT/Library/Application Support/pd-managed-config-backup/$BUILD"
  CREATED_LIST="$BACKUP_DIR/created-files.txt"
}

# Copy an existing file to the backup folder once (the first backup is the original),
# or remember that the scenarios created it so cleanup.sh can delete it.
pd_track() {
  local file="$1"
  local backup="$BACKUP_DIR/files$file"
  mkdir -p "$BACKUP_DIR"
  touch "$CREATED_LIST"
  if [ -e "$backup" ] || grep -Fxq "$file" "$CREATED_LIST"; then
    return 0
  fi
  if [ -e "$file" ]; then
    mkdir -p "$(dirname "$backup")"
    cp -p "$file" "$backup"
    echo "Backed up existing $file"
  else
    echo "$file" >>"$CREATED_LIST"
  fi
}

# Write stdin to a file after tracking it
pd_write() {
  local file="$1"
  pd_track "$file"
  mkdir -p "$(dirname "$file")"
  cat >"$file"
}

# Remove a file after tracking it (so an original is backed up before it disappears)
pd_remove() {
  local file="$1"
  if [ -e "$file" ]; then
    pd_track "$file"
    rm -f "$file"
  fi
}

# Start every scenario from the same baseline: no managed JSON files and no user settings.json
pd_reset_config_files() {
  pd_remove "$USER_SETTINGS_FILE"
  pd_remove "$DEFAULT_SETTINGS_FILE"
  pd_remove "$LOCKED_FILE"
}

# Hand user-scoped files back to the invoking user when run through sudo
pd_fix_ownership() {
  if [ -n "${SUDO_USER:-}" ] && [ -z "$TEST_ROOT" ]; then
    chown -R "$SUDO_USER" "$USER_DATA_DIR" 2>/dev/null || true
    chown "$SUDO_USER" "$REAL_HOME/.config/containers" "$REGISTRIES_CONF" 2>/dev/null || true
  fi
}

# Validate the files a scenario wrote: plists with plutil, JSON with JavaScript's JSON.parse
pd_validate() {
  local file
  for file in "$@"; do
    [ -e "$file" ] || continue
    case "$file" in
      *.plist)
        /usr/bin/plutil -lint -s -- "$file" || { echo "Invalid plist written: $file" >&2; exit 1; }
        ;;
      *)
        /usr/bin/osascript -l JavaScript \
          -e 'ObjC.import("Foundation")' \
          -e 'function run(argv) { JSON.parse($.NSString.stringWithContentsOfFileEncodingError(argv[0], $.NSUTF8StringEncoding, null).js) }' \
          "$file" >/dev/null 2>&1 || { echo "Invalid JSON written: $file" >&2; exit 1; }
        ;;
    esac
  done
}

pd_print_files() {
  echo ""
  echo "Files written (build: $BUILD):"
  local file
  for file in "$@"; do
    echo "  $file"
  done
  echo ""
  echo "Quit $APP_NAME completely (Cmd+Q) before running a scenario, then start it again."
  echo "Logs: Help > Troubleshooting > Logs, look for lines starting with [Managed-by]."
}
