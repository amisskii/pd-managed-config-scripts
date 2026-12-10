#!/usr/bin/env bash
# Scenario: Managed registries (registries.preferred, registries.defaults)
# Sheet row: "Managed registries"
# Docs: https://podman-desktop.io/docs/configuration/managed-configuration-use-cases#configuring-default-registries-and-mirrors
#
#   registries.preferred - default + locked: read-only "Preferred" field on Settings > Registries
#   registries.defaults  - default: entries merged into registries.conf by the Podman extension
#                          (quay.io with a mirror, docker.io, and a blocked registry)
#
# On macOS the Podman extension writes $HOME/.config/containers/registries.conf on the host.
# The Podman machine reads it through a symlink in /etc/containers/registries.conf.d/.
# The machine must be running when Podman Desktop starts, otherwise nothing is written.
# An existing registries.conf is backed up first and restored by cleanup.sh.
#
# Usage: sudo ./scenario-managed-registries.sh [community|redhat]

. "$(dirname "$0")/lib/common.sh"
pd_init "$@"
pd_reset_config_files
# Back up (or mark as created) the host registries.conf the extension is going to write
pd_track "$REGISTRIES_CONF"

pd_write "$DEFAULT_SETTINGS_FILE" <<'EOF'
{
  "registries.preferred": "quay.io, docker.io",
  "registries.defaults": [
    {
      "registry": {
        "prefix": "quay.io",
        "location": "quay.io"
      }
    },
    {
      "registry.mirror": {
        "location": "mirror.pdtest.example.com"
      }
    },
    {
      "registry": {
        "prefix": "docker.io",
        "location": "docker.io"
      }
    },
    {
      "registry": {
        "prefix": "blocked.pdtest.example.com",
        "location": "blocked.pdtest.example.com",
        "blocked": true
      }
    }
  ]
}
EOF

pd_write "$LOCKED_FILE" <<'EOF'
{
  "locked": ["registries.preferred"]
}
EOF

pd_validate "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"
pd_fix_ownership
pd_print_files "$DEFAULT_SETTINGS_FILE" "$LOCKED_FILE"

cat <<EOF
Before starting: make sure the Podman machine is running (podman machine start).
Verify:
  Settings > Registries  - "Preferred" shows "quay.io, docker.io", managed label, read-only
  Host file              - cat "$REGISTRIES_CONF"
                           has [[registry]] quay.io with a [[registry.mirror]] mirror.pdtest.example.com,
                           docker.io, and blocked.pdtest.example.com with blocked = true
  Inside the machine     - podman machine ssh 'ls -l /etc/containers/registries.conf.d/'
                           shows a symlink to the host file. If the folder or symlink is missing,
                           Podman Desktop warns "The registries configuration file is not mounted
                           in the Podman VM" and writes nothing (record that as the result).
  Blocked registry       - Pull "blocked.pdtest.example.com/foo" from Images > Pull: fails as blocked
  Image search           - Images > Pull, type "podman/hel": suggestions come from the preferred
                           registries (quay.io results such as quay.io/podman/hello are offered)
EOF
