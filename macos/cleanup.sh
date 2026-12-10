#!/usr/bin/env bash
# Cleanup: undo what the scenario scripts changed.
#   - deletes every file the scenarios created (managed JSON files, test plists,
#     registries.conf, the env/file test extension, ...)
#   - puts back every file that existed before the first scenario ran (for example a real,
#     administrator-deployed default-settings.json or your own settings.json)
#
# Usage:
#   sudo ./cleanup.sh [community|redhat] [--wipe-app-data]
#
# --wipe-app-data also removes the Electron app data folder and the whole
# ~/.local/share/<build> data folder (installed extensions, extension storage, logs) for a
# first-start state, as earlier versions of this script always did. Your original
# settings.json is still restored afterwards.

. "$(dirname "$0")/lib/common.sh"
WIPE=false
ARGS=()
for arg in "$@"; do
  case "$arg" in
    --wipe-app-data) WIPE=true ;;
    *) ARGS+=("$arg") ;;
  esac
done
pd_init "${ARGS[@]+"${ARGS[@]}"}"

if [ ! -d "$BACKUP_DIR" ] && [ "$WIPE" = false ]; then
  echo "Nothing to clean up for build '$BUILD' (no $BACKUP_DIR)."
  exit 0
fi

# 1. Delete the files the scenarios created
if [ -f "$CREATED_LIST" ]; then
  while IFS= read -r file; do
    [ -n "$file" ] || continue
    if [ -e "$file" ]; then
      rm -f "$file"
      echo "Removed  $file"
    fi
  done <"$CREATED_LIST"
fi
rm -rf "$REAL_HOME/.pdtest-mc"

# 2. Optional full reset of the app data
if [ "$WIPE" = true ]; then
  for dir in "$APP_DATA_DIR" "$USER_DATA_DIR"; do
    if [ -d "$dir" ]; then
      rm -rf "$dir"
      echo "Removed  $dir"
    fi
  done
fi

# 3. Restore the originals
if [ -d "$BACKUP_DIR/files" ]; then
  while IFS= read -r -d '' backup; do
    original="${backup#"$BACKUP_DIR/files"}"
    mkdir -p "$(dirname "$original")"
    cp -p "$backup" "$original"
    echo "Restored $original"
  done < <(find "$BACKUP_DIR/files" -type f -print0)
fi

if [ -n "${SUDO_USER:-}" ] && [ -z "$TEST_ROOT" ] && [ -d "$USER_DATA_DIR" ]; then
  chown -R "$SUDO_USER" "$USER_DATA_DIR" 2>/dev/null || true
fi

rm -rf "$BACKUP_DIR"
echo ""
echo "Cleanup complete (build: $BUILD). Quit and restart $APP_NAME to load the restored configuration."
