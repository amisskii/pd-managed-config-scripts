# Podman Desktop Managed Configuration — Scripts

Scripts that set up managed configuration files for testing Podman Desktop's [managed configuration](https://podman-desktop.io/docs/configuration) feature. Windows scripts are in PowerShell at the repo root; macOS scripts are Bash, in `macos/`.

Each script writes the necessary `settings.json`, `default-settings.json`, and/or `locked.json` files to their platform's paths, then prints what to verify in the UI.

## Scripts

The "Test case" column is the case name in the release testing sheet.

| Script | Test case | Source | What it configures |
|--------|-----------|--------|--------------------|
| `scenario-combined` | Combined testing scenario | [scenario-x-combined](https://github.com/odockal/podman-desktop-qe/blob/main/docs/scenarios/managed-configuration/scenario-x-combined.md) | Multiple properties with different user/default/locked combinations |
| `scenario-managed-registries` (macOS only) | Managed registries | [use cases doc](https://podman-desktop.io/docs/configuration/managed-configuration-use-cases) | Locked `registries.preferred`; `registries.defaults` with a mirror and a blocked registry, merged into `registries.conf` |
| `scenario-proxy-managed-label` | Proxy now supports managed configuration | [Issue #15206](https://github.com/podman-desktop/podman-desktop/issues/15206) | Locked HTTP/HTTPS proxy, plus unlocked mode and no-proxy defaults that the user can override (macOS) |
| `scenario-disable-local-extensions` | Disable local extensions | [PR #16457](https://github.com/podman-desktop/podman-desktop/pull/16457) | Hides the "Local Extensions" tab |
| `scenario-disable-extension-catalog` | Disable extension catalog | [PR #16425](https://github.com/podman-desktop/podman-desktop/pull/16425) | Hides the extension catalog everywhere |
| `scenario-disable-custom-extensions` (macOS only) | Disable custom extensions | [PR #16296](https://github.com/podman-desktop/podman-desktop/pull/16296) | Hides the "Install custom..." button |
| `scenario-restrict-provider-updates` | Disable providers update option | [PR #17878](https://github.com/podman-desktop/podman-desktop/pull/17878) (closes [#17877](https://github.com/podman-desktop/podman-desktop/issues/17877), [#16484](https://github.com/podman-desktop/podman-desktop/issues/16484)) | `providers.allowUpdate: []` hides every provider update button; on macOS a second argument `podman` allows only Podman. The sheet's key `providers.disableUpdate` no longer exists. |
| `scenario-disable-app-update` | Disable in-app updates | [PR #17682](https://github.com/podman-desktop/podman-desktop/pull/17682) (closes [#16483](https://github.com/podman-desktop/podman-desktop/issues/16483)) | Sets `preferences.update.appUpdate: false` — no update checks or prompts on startup |
| `scenario-env-file-defaults` (macOS only) | Support env: or file: configuration defaults | [PR #18797](https://github.com/podman-desktop/podman-desktop/pull/18797) (issue [#18788](https://github.com/podman-desktop/podman-desktop/issues/18788)) | Creates a small test extension with `env:`/`file:` property defaults, loaded as a development folder |
| `scenario-mdm-plist` (macOS only) | macOS MDM / plist managed preferences | [PR #20023](https://github.com/podman-desktop/podman-desktop/pull/20023) | Device and per-user plists in `/Library/Managed Preferences`, combined with the JSON files |
| `cleanup` | — | — | Undoes the scenarios between test runs (see each platform) |

`scenario-wsl-error-mock.ps1` is Windows-only (it mocks a WSL service error) and has no macOS equivalent.

## Windows

Each script takes an optional `community` (default) or `redhat` argument — or the `PD_BUILD=redhat` environment variable — to target either the community build (Podman Desktop) or the Red Hat build of Podman Desktop, which use different managed-config paths.

### File Locations

| File | Community build | Red Hat build |
|------|------------------|----------------|
| User settings | `%USERPROFILE%\.local\share\containers\podman-desktop\configuration\settings.json` | `%USERPROFILE%\.local\share\redhat\podman-desktop\configuration\settings.json` |
| Managed defaults | `%PROGRAMDATA%\Podman Desktop\default-settings.json` | `%PROGRAMDATA%\Red Hat\Podman Desktop\default-settings.json` |
| Locked settings | `%PROGRAMDATA%\Podman Desktop\locked.json` | `%PROGRAMDATA%\Red Hat\Podman Desktop\locked.json` |
| Electron app data (removed by `cleanup.ps1`) | `%APPDATA%\Podman Desktop` | `%APPDATA%\Red Hat build of Podman Desktop` |

The Red Hat build's Electron app data folder name mirrors the macOS one and has not been verified on Windows.

### Usage

1. Close Podman Desktop
2. Run a scenario script in PowerShell (may need admin for `%PROGRAMDATA%`):
   ```powershell
   .\scenario-combined.ps1            # community build (default)
   .\scenario-combined.ps1 redhat     # Red Hat build
   ```
3. Start Podman Desktop and verify the UI behavior
4. Run `.\cleanup.ps1 [community|redhat]` before switching to another scenario

## macOS

Scripts are in [`macos/`](macos/). Each script takes an optional `community` (default) or `redhat` argument — or `PD_BUILD=redhat` — to target either the community build (Podman Desktop) or the Red Hat build of Podman Desktop, which use different bundle IDs and managed-config paths.

### File Locations

| File | Community build | Red Hat build |
|------|------------------|----------------|
| User settings | `~/.local/share/containers/podman-desktop/configuration/settings.json` | `~/.local/share/redhat/podman-desktop/configuration/settings.json` |
| Managed defaults | `/Library/Application Support/io.podman_desktop.PodmanDesktop/default-settings.json` | `/Library/Application Support/com.redhat.PodmanDesktop/default-settings.json` |
| Locked settings | `/Library/Application Support/io.podman_desktop.PodmanDesktop/locked.json` | `/Library/Application Support/com.redhat.PodmanDesktop/locked.json` |
| Device MDM plist | `/Library/Managed Preferences/io.podman_desktop.PodmanDesktop.plist` | `/Library/Managed Preferences/com.redhat.PodmanDesktop.plist` |
| Per-user MDM plist | `/Library/Managed Preferences/<user>/io.podman_desktop.PodmanDesktop.plist` | `/Library/Managed Preferences/<user>/com.redhat.PodmanDesktop.plist` |
| Registries file written by the Podman extension | `~/.config/containers/registries.conf` | same |
| Electron app data (removed by `cleanup.sh --wipe-app-data`) | `~/Library/Application Support/Podman Desktop` | `~/Library/Application Support/Red Hat build of Podman Desktop` |

### Usage

1. Quit Podman Desktop (Cmd+Q)
2. Run a scenario script (needs `sudo` to write under `/Library`; user-scoped files are chowned back to you automatically):
   ```bash
   cd macos
   sudo ./scenario-combined.sh            # community build (default)
   sudo ./scenario-combined.sh redhat     # Red Hat build
   ```
3. Start Podman Desktop and check what the script printed under "Verify"
4. Run `sudo ./cleanup.sh [community|redhat]` when you are done

Scenarios can be run one after another; each one starts by removing the managed JSON files and the user `settings.json`.

### Backups and cleanup

The scripts never lose a file that was there before:

- The first time a scenario replaces or removes a file that already exists (for example an administrator-deployed `default-settings.json`, or your own `settings.json`), the original is copied to `/Library/Application Support/pd-managed-config-backup/<build>/`.
- Files the scenarios create are listed in `created-files.txt` in the same folder.
- `cleanup.sh` deletes the created files, puts every original back, and removes the backup folder.
- `cleanup.sh <build> --wipe-app-data` also removes the Electron app data and `~/.local/share/<build>/podman-desktop` for a first-start state. Your original `settings.json` is still restored.

`scenario-mdm-plist.sh` refuses to run when a plist for the app already exists in `/Library/Managed Preferences` (a real policy). On an MDM-enrolled Mac the MDM client may remove the test plists at its next refresh; in that case deliver them through the MDM console instead.

### Testing the scripts without sudo

Set `PD_TEST_ROOT` to a scratch folder: every system path is prefixed with it and the root check is skipped.

```bash
PD_TEST_ROOT=/tmp/pdmc-root ./scenario-mdm-plist.sh redhat
```

### Scenario notes

- `scenario-managed-registries`: start the Podman machine before Podman Desktop. On macOS the file is written on the host and read by the machine through a symlink in `/etc/containers/registries.conf.d/`; if the symlink is missing, Podman Desktop warns and writes nothing.
- `scenario-env-file-defaults`: start the app from Terminal with the command the script prints (`open -n -a ... --env ...`), so it gets the test variables. An app started from the Dock does not see shell variables.
- `scenario-restrict-provider-updates`: an update button only appears when an update exists, so install an older Podman or Compose first.
