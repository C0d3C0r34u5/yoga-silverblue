# yoga-silverblue command cheat sheet

Quick terminal commands for the installed Lenovo Yoga Pro 14 ASP9 running the
`yoga-silverblue` bootc image (`ghcr.io/c0d3c0r34u5/yoga-silverblue:45`).

## Update the installed system

Updates are **not applied automatically** (the bootc auto-update timer is left
disabled on purpose). Run these whenever convenient — weekly is plenty, or when
GNOME Software notifies you.

```bash
# Check whether a newer published image exists
sudo bootc upgrade --check

# Download and stage the latest image (applies on next reboot)
sudo bootc upgrade

# Reboot to boot into the staged image
systemctl reboot
```

Stage and reboot in one command:

```bash
sudo bootc upgrade --apply
```

Check current deployed/staged image state:

```bash
sudo bootc status
```

GUI alternative: **GNOME Software → Updates → Download/Install**, then reboot.

Updates are A/B style: the running system is untouched until reboot, and the
previous image remains available if something goes wrong.

## Flatpaks

Flatpaks are separate from the bootc image and install/update normally:

- Install/update: **GNOME Software → Explore / Updates**
- Or from a terminal:

```bash
flatpak update
flatpak list
flatpak remotes
```

Extension Manager is preinstalled on first boot by `flatpak-preinstall.service`.

## `overlay-dnf` helper

`overlay-dnf` is baked into the image at `/usr/bin/overlay-dnf`. It manages
`overlay.yaml`, the single source of truth for image packages/apps/extensions.

### Read-only / local commands (work without a git clone)

When no local checkout is found, `overlay-dnf` fetches `overlay.yaml` online from
`https://raw.githubusercontent.com/C0d3C0r34u5/yoga-silverblue/main/overlay.yaml`.

```bash
overlay-dnf list                 # show overlay packages + installed state
overlay-dnf list --json          # machine-readable
overlay-dnf status               # show repo/git/bootc status
overlay-dnf check-update         # check pinned apps for newer upstream releases
overlay-dnf check-update --json
```

### Update the installed system with `overlay-dnf`

```bash
# Stage the latest published image with bootc upgrade (no clone required)
overlay-dnf update

# Stage and immediately reboot into the update
overlay-dnf update --apply

# Ignore uncommitted local overlay.yaml changes (only relevant with a clone)
overlay-dnf update --force
```

### Edit packages (requires a local clone + push access)

On the installed laptop, clone the repo first:

```bash
git clone https://github.com/C0d3C0r34u5/yoga-silverblue.git ~/Projects/yoga-silverblue
```

Then:

```bash
overlay-dnf install htop             # add a package to overlay.yaml
overlay-dnf install htop --dry-run   # preview the diff only
overlay-dnf remove gnome-boxes       # remove from overlay / mark base pkg for removal
overlay-dnf restore gnome-boxes      # undo a base-package removal
overlay-dnf upgrade                  # bump pinned apps (OpenCode, Nerd Font) in overlay.yaml
overlay-dnf upgrade --dry-run        # preview pinned-app updates only
```

Use `--push` to commit and push the `overlay.yaml` change so GitHub Actions
rebuilds the image:

```bash
overlay-dnf install htop --push
overlay-dnf upgrade --push
```

Then wait for the **Build image** GitHub Actions workflow to finish, and on the
laptop run:

```bash
sudo bootc upgrade
systemctl reboot
```

Pushing edits from the laptop needs authentication once (not needed for updates
or read-only `overlay-dnf`):

```bash
gh auth login
gh auth setup-git
```

Or make package edits on the dev machine and push from there.

Useful flags:

- `--repo /path/to/yoga-silverblue` or `YOGA_REPO=/path/to/yoga-silverblue` —
  choose a specific checkout
- `--dry-run` — show changes without writing
- `--no-build` — edit `overlay.yaml` only (dev host; skip local image build)
- `--push` — commit and push `overlay.yaml` (editing commands)
- `--force` — bypass safety checks (e.g. uncommitted local changes on `update`)

Special apps (`google-chrome-stable`, `opencode`, `lazyvim`, `nerd-font`) are
managed in the `apps:` section of `overlay.yaml`; `overlay-dnf` rejects them as
package names.

## Handy verification commands

```bash
gh --version
git --version
opencode --version
nvim
flatpak list | grep -i ExtensionManager
gnome-extensions list --enabled
systemctl --user status wallpaper-theme-sync.service
vainfo
```

## Repository / CI

- Repo: https://github.com/C0d3C0r34u5/yoga-silverblue
- Image: `ghcr.io/c0d3c0r34u5/yoga-silverblue:45`
- Image CI build: pushes touching `overlay.yaml`, `scripts/`, `files/`,
  `extensions/`, `rootfs/` or `.github/workflows/build.yml`; daily at `17 4 UTC`
- ISO build: `.github/workflows/iso.yml` (`workflow_dispatch` or `v*` tags);
  docs-only edits do not trigger an image rebuild

```bash
# On the dev machine with gh authenticated: trigger an image rebuild manually
gh workflow run build.yml
# Build installer ISO workflow
gh workflow run iso.yml
```
