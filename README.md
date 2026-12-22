# yoga-silverblue

Personal hybrid Fedora Silverblue 45 (bootc) image for a Lenovo Yoga Pro 14 ASP9
(Ryzen AI 9 365 / Radeon 880M / 32 GB RAM / 1 TB NVMe).

The goal is a reproducible, image-based desktop that keeps the Silverblue model
while letting packages be managed declaratively through `overlay.yaml`.

## Current status

**Milestone 1 — working base image with packages, apps and GNOME extensions**

- [x] Public repo + `overlay.yaml` schema
- [x] Containerfile renderer and local rootless Podman build script
- [x] Remove Firefox (GNOME Boxes and LibreOffice are already absent in the base)
- [x] RPM Fusion codecs + AMD VA-API media stack
- [x] Google Chrome stable, OpenCode CLI, Neovim + LazyVim starter, Nerd Font
- [x] GNOME desktop apps and current workstation extensions
- [x] Flathub remote configured; Extension Manager preinstalled via flatpak preinstall service on first boot
- [x] Boot the built image in QEMU/KVM (GNOME desktop reached)

**Milestone 2 — theming port**

- [x] Port the wallpaper-derived accent color, folder/Files icon recoloring,
      GTK3/GTK4 CSS, Qt5/Qt6 palettes, Flatpak theming and systemd user service
      into the image (verified in the QEMU VM: light/dark toggle, day/night
      accent switching, generated icon themes and Qt palettes)

**Milestone 3 — installer ISO + automation**

- [x] Interactive installer ISO built with `bootc-image-builder` + `files/iso-config.toml`
      (booted in QEMU; Anaconda Installation Summary and storage LUKS checkbox verified)
- [x] Full QEMU install from ISO including LUKS + first boot verification
      (installed to virtual disk with LUKS passphrase, unlocked at boot, logged into GNOME,
      verified theming service, extensions, Extension Manager flatpak, and GNOME Software)
- [x] GNOME Software click-through Flatpak install verified in VM (Flatseal 2.4.1 installed from GUI)
- [x] GitHub Actions image build/push to GHCR (public image at
      `ghcr.io/c0d3c0r34u5/yoga-silverblue:45`)
- [x] `overlay-dnf` helper (`list`, `install`, `remove`, `restore`, `status`, `check-update`, `upgrade`, `update`),
      including online `overlay.yaml` lookup when no local clone exists
- [x] Extension Manager Flatpak preinstalled on first boot via `flatpak-preinstall.service`
- [x] `git` and GitHub CLI (`gh`) included in the image
- [x] GSConnect and other extensions work system-wide (GSConnect schema, D-Bus service,
      desktop entries and icons installed under `/usr/share`)
- [x] GitHub Actions ISO workflow (`.github/workflows/iso.yml`) builds the interactive
      installer ISO on `ubuntu-22.04`, uploads it as the `yoga-silverblue-installer-iso`
      workflow artifact (with `SHA256SUMS`), and optionally publishes a GitHub Release
      with <2 GiB split parts via `workflow_dispatch` `release_tag` or a `v*` tag
      (artifact upload verified; split-release publishing untested)
- [x] Installed on the target Lenovo Yoga Pro 14 ASP9 with LUKS + first-boot verification
      (daily updates via `sudo bootc upgrade`; Flatpaks via GNOME Software)

## Layout

```
overlay.yaml                     # single source of truth for image contents
scripts/render_containerfile.py  # overlay.yaml -> build/Containerfile
scripts/build.sh                 # render + podman build
scripts/overlay-dnf              # list/install/remove/restore packages via overlay.yaml
rootfs/                          # files copied into the image (theming service, env, systemd)
files/skel/                      # copied to /etc/skel (Neovim/LazyVim starter, ...)
files/etc/dconf/...              # system dconf defaults (enabled extensions)
extensions/gnome-shell/          # GNOME extensions baked system-wide
.github/workflows/build.yml      # builds and pushes the image to GHCR
build/                           # generated/ignored build outputs
AGENTS.md                        # project memory/context for AI agents (OpenCode reads automatically)
COMMANDS.md                      # quick command cheat sheet (updates + overlay-dnf)
```

## Building locally

Requirements on the build host: rootless Podman, `python3-pyyaml`.

```bash
./scripts/build.sh
```

This renders `build/Containerfile` from `overlay.yaml` and builds
`localhost/yoga-silverblue:dev`. Override the tag with `IMAGE=...`.

Inspect the generated Containerfile in `build/Containerfile` before building if
you want to see exactly what `overlay.yaml` produces.

## Editing the image

Edit `overlay.yaml`, then rebuild:

- `packages.remove`: RPMs removed from the base (absent packages are skipped)
- `packages.install`: RPMs added to the image
- `repos`: enable RPM Fusion free/nonfree and Google Chrome repo
- `apps`: pinned OpenCode, Nerd Font, Chrome and LazyVim toggles
- `extensions.enabled`: GNOME Shell extensions copied from `extensions/gnome-shell/`
- `theming.enabled`: theming service/rootfs toggle

### overlay-dnf helper

`scripts/overlay-dnf` (also installed in the image at `/usr/bin/overlay-dnf`)
edits `overlay.yaml` while preserving its comments and formatting:

```bash
overlay-dnf list                      # show overlay packages + installed state
overlay-dnf list --json               # machine-readable
overlay-dnf install htop              # add to packages.install
overlay-dnf install htop --dry-run    # preview diff only
overlay-dnf install htop --no-build   # edit only, skip build
overlay-dnf remove htop               # remove from overlay install list
overlay-dnf remove gnome-boxes        # mark a base package for removal
overlay-dnf restore gnome-boxes       # undo a base package removal
overlay-dnf status                    # repo/git/bootc status
overlay-dnf check-update              # check pinned apps for newer upstream releases
overlay-dnf upgrade                   # update pinned apps in overlay.yaml to latest
overlay-dnf upgrade --dry-run         # preview pinned-app updates only
overlay-dnf update                    # local build (dev) or stage bootc image update
```

`check-update` checks the pinned GitHub-release apps (`opencode`, `nerd_font`) for
newer releases and prints their latest version/URL/SHA256. RPMs, Chrome and the
Silverblue base image are not version-pinned in `overlay.yaml`; they pick up
updates automatically on the next image rebuild. `upgrade` updates the
version/URL/SHA256 fields in `overlay.yaml` for any pinned app that has a newer
release, then follows the normal edit/build/push flow.

The GitHub Actions workflow runs on pushes, manual dispatch, and a daily schedule
(`17 4 * * *` UTC), so base, RPM and Chrome updates are rebuilt and published
automatically.

- If a package is in `packages.install`, `remove` removes it from the overlay list.
- If it is not in the overlay list, `remove` checks the running system and adds it
  to `packages.remove`.
- Special apps (Chrome, OpenCode, Nerd Font, LazyVim) are managed in the `apps:`
  section of `overlay.yaml`; `overlay-dnf` rejects them as package names.
- On this Workstation, `install`/`remove` rebuild the local image by default
  (`--no-build` skips that). On a bootc Silverblue host, they edit `overlay.yaml`,
  then you commit/push (or use `--push`), let GitHub Actions publish, and run
  `overlay-dnf update` to stage the update via `bootc upgrade`.
- A local checkout is optional for read-only commands (`list`, `status`,
  `check-update`) and for `overlay-dnf update` on a bootc host: when no local
  `overlay.yaml` is found, `overlay-dnf` fetches it online from
  `https://raw.githubusercontent.com/C0d3C0r34u5/yoga-silverblue/main/overlay.yaml`
  and `update` stages the published GHCR image directly with `bootc upgrade`.
  Commands that edit `overlay.yaml` (`install`, `remove`, `restore`, `upgrade`)
  still need a local clone; if missing, the helper prints the `git clone` command.

## What's baked in so far

- **Base:** `quay.io/fedora/fedora-silverblue:45` (bootc, kernel 7.3.9)
- **Removed:** Firefox (`firefox`, `firefox-langpacks`); GNOME Boxes and LibreOffice
  were not present in the Silverblue 45 base
- **GNOME apps:** Text Editor, Calculator, Calendar, Clocks, Weather, Contacts,
  Loupe (Image Viewer), Papers, GNOME Tweaks
- **Containers/theming packages:** `distrobox`, `adw-gtk3-theme`, `qt5ct`, `qt6ct`
- **Dev/CLI tools:** `git`, GitHub CLI (`gh`)
- **Neovim stack:** `neovim`, `ripgrep`, `fd-find`, `lazygit`, `gcc`, `make`, `unzip`
- **Codecs / AMD media on Radeon 880M:** RPM Fusion full `ffmpeg`,
  `libavcodec-freeworld`, `gstreamer1-plugins-bad-freeworld`, `gstreamer1-plugins-ugly`,
  `gstreamer1-plugin-openh264`, `mesa-va-drivers-freeworld`, `libva-utils`, `vulkan-tools`
- **Apps:** Google Chrome stable (Google RPM repo), OpenCode CLI `v2.6.6` (pinned,
  checksum-verified, installed at `/usr/bin/opencode`), JetBrainsMono Nerd Font `v3.5.1`
- **Neovim/LazyVim:** starter config in `/etc/skel/.config/nvim` with
  `vim.g.have_nerd_font = true`; first launch downloads plugins from `lazy-lock.json`
- **Extensions enabled system-wide:** AppIndicator, ArcMenu, Caffeine, Dash to Panel,
  GSConnect (plus Fedora's background-logo)
- **Flatpak:** Flathub remote configured; Extension Manager
  (`com.mattjakeman.ExtensionManager`) declared in `overlay.yaml` and installed
  on first boot by `flatpak-preinstall.service`

## Building the installer ISO

The installer ISO uses `bootc-image-builder` with `anaconda-iso` and a custom
config file (`files/iso-config.toml`) containing an empty kickstart. That puts
Anaconda into **interactive mode** while `bootc-image-builder` still auto-adds
the `ostreecontainer` install directive. Without this config, `anaconda-iso`
performs an automated kickstart install (no user/LUKS prompts).

Run rootful (needs admin auth via `sudo`/`pkexec`):

```bash
sudo ./scripts/build-iso.sh
# or a specific image:
sudo ./scripts/build-iso.sh ghcr.io/c0d3c0r34u5/yoga-silverblue:45
```

Output: `build/iso-interactive/bootiso/install.iso` (~4.6 GB).

> Note: `bootc-installer` type requires an undocumented
> `--installer-payload-ref`; `anaconda-iso` with the empty kickstart is the
> tested interactive Anaconda path for this image.

## CI installer ISO (GitHub Actions)

The `.github/workflows/iso.yml` workflow builds the same interactive ISO from the
published GHCR image and uploads it as the `yoga-silverblue-installer-iso` Actions
artifact (14-day retention, includes `SHA256SUMS`):

```bash
# build + upload workflow artifact only
gh workflow run iso.yml
# also create/attach a GitHub Release with the ISO split into 1900M parts:
gh workflow run iso.yml -f release_tag=v0.1.0
```

It runs on `ubuntu-22.04` because GitHub's Ubuntu 26.04 runner image ships an
AppArmor `bwrap-userns-restrict` policy that blocks osbuild's nested mounts
(`mount: /run/osbuild/tree/dev: permission denied`).

## Hardware notes

- Radeon 880M uses the in-kernel `amdgpu` driver and Mesa RADV; no proprietary
  AMDGPU-PRO driver is needed.
- RPM Fusion `mesa-va-drivers-freeworld` provides full VA-API codecs; verify later
  with `vainfo` inside the built system.
- ROCm and XDNA NPU support are intentionally out of scope for v1.

## Notes

- The custom image is not signed by Fedora. Secure Boot will need to be disabled
  or custom signing added later.
- The installer ISO will use the normal interactive Anaconda flow with optional
  LUKS encryption.
- Extensions in `extensions/gnome-shell/` are copied from the workstation and
  remain the property of their respective authors.
