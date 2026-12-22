# AGENTS.md — context for AI coding agents (OpenCode)

> This file is the project memory/context. If you are an AI agent starting in a
> fresh checkout, read this first, then `README.md` and `overlay.yaml`.

## Project

Custom, personal **Fedora Silverblue 45 (bootc)** image for a **Lenovo Yoga Pro 14
ASP9**:

- CPU: AMD Ryzen AI 9 365 (Strix Point)
- GPU: Radeon 880M (integrated)
- RAM: 32 GB
- Disk: 1 TB NVMe (LUKS encrypted)
- Target desktop: GNOME 51 (Wayland)

The goal is a reproducible hybrid immutable desktop: packages are managed
declaratively in `overlay.yaml`; the repo builds an OCI bootc image, published
publicly to GHCR, and installed/updated via bootc.

- Public GitHub repo: https://github.com/C0d3C0r34u5/yoga-silverblue
- Public image: `ghcr.io/c0d3c0r34u5/yoga-silverblue:45`
- GitHub owner: `C0d3C0r34u5`
- Local workstation checkout (dev machine): `~/Projects/yoga-silverblue`

## Quick reference for a fresh OpenCode session on the installed laptop

If you are reading this on the **installed Lenovo laptop** (not the dev host),
first make sure this repo is cloned somewhere OpenCode can see it, e.g.
`~/Projects/yoga-silverblue` (`git clone https://github.com/C0d3C0r34u5/yoga-silverblue.git ~/Projects/yoga-silverblue`).
This file (`AGENTS.md`) and `overlay.yaml` are the source of truth; `README.md`
has user-facing docs. There is no separate file named "manifest" — `overlay.yaml`
is the image manifest, `AGENTS.md` is the project memory.

- **System:** Fedora Silverblue 45 bootc, installed from the interactive CI ISO
  with LUKS. Tracks `ghcr.io/c0d3c0r34u5/yoga-silverblue:45`.
- **Update the OS:** `sudo bootc upgrade` then `systemctl reboot` (or GNOME
  Software → Updates). No automatic `bootc-fetch-apply-updates.timer` is enabled
  by choice. Updates are A/B staged, running system untouched until reboot.
- **Flatpaks:** install/update through GNOME Software (or `flatpak update`);
  Flathub remote configured; Extension Manager preinstalled on first boot via
  `flatpak-preinstall.service`.
- **`overlay-dnf`:** baked at `/usr/bin/overlay-dnf`. `list`, `status`,
  `check-update` work without a repo clone (fetch `overlay.yaml` online from
  GitHub); `update` works without a clone (`pkexec bootc upgrade`, `--apply` to
  reboot). Editing commands (`install`, `remove`, `restore`, `upgrade`) need a
  local clone and push credentials (`gh auth login` or SSH key; git/gh are
  installed in the image, but no credentials are configured by default).
- **Package change flow:** edit `overlay.yaml` (or use `overlay-dnf` with
  `--push`) → GitHub Actions `build.yml` rebuilds/pushes image → on laptop
  `sudo bootc upgrade` / `overlay-dnf update` → reboot.
- **What is in the image:** Chrome, OpenCode `v2.6.6` (`/usr/bin/opencode`),
  Neovim/LazyVim starter (`~/.config/nvim` copied from `/etc/skel`), Nerd Font
  (`/usr/share/fonts/JetBrainsMonoNerdFont`), GNOME apps, RPM Fusion/AMD VA-API
  stack, distrobox, qt5ct/qt6ct, `git`, `gh`, system-wide extensions (AppIndicator,
  ArcMenu, Caffeine, Dash to Panel, GSConnect), theming user service
  (`/usr/bin/wallpaper-theme-sync`), Flathub remote, Extension Manager preinstall.
  Firefox removed.
- **GSConnect fix:** if GSConnect errors, check
  `/usr/share/glib-2.0/schemas/org.gnome.Shell.Extensions.GSConnect.gschema.xml`,
  `glib-compile-schemas /usr/share/glib-2.0/schemas`, and that
  `/usr/share/gnome-shell/extensions/gsconnect@andyholmes.github.io/config.js`
  points `PACKAGE_DATADIR`/`GSETTINGS_SCHEMA_DIR` to `/usr/share/...` (fixed in
  `8eb4d93`).
- **CI:** `build.yml` builds/pushes daily at `17 4 * * *` UTC + on pushes touching
  `overlay.yaml`/`scripts`/`files`/`extensions`/`rootfs`/workflow. `iso.yml`
  builds installer ISO on `ubuntu-22.04` (dispatch or `v*` tags; optional
  `release_tag` for split release; release path untested). Docs-only pushes
  (`README.md`, `AGENTS.md`) do not trigger an image build.
- **Dev host vs laptop:** the dev host is this same workstation path
  `~/Projects/yoga-silverblue`; it has full local build tooling/podman history
  documented below. The laptop only needs the clone for reference/editing.

## User preferences / working style

- Wants to learn as we build; explain commands/concepts in plain language.
- Do not make surprising destructive changes; explain before large changes.
- Laptop LUKS encryption is important; installer must keep optional LUKS.
- Repo and GHCR image are public (no secrets in repo).

## Decisions locked in

1. **Hybrid/dnf model: A + C**
   - A: `dnf` runs at image build time inside the Containerfile, driven by
     `overlay.yaml`.
   - C: `overlay-dnf` host helper edits `overlay.yaml`, validates, rebuilds, and
     integrates with `bootc upgrade` on the installed system.
2. **AMD extras:** desktop/media acceleration only (no ROCm/NPU for v1).
3. **Repo/image name:** `yoga-silverblue`, public GitHub + public GHCR.
4. **Chrome:** Google Chrome stable via Google RPM repo baked into image.
5. **OpenCode:** system-wide CLI, pinned GitHub release (`v2.6.6` at time of
   writing), installed at `/usr/bin/opencode`, SHA256 verified.
6. **Neovim/LazyVim:** Neovim + ripgrep/fd-find/lazygit/gcc/make/unzip in image;
   JetBrainsMono Nerd Font pinned in `/usr/share/fonts/JetBrainsMonoNerdFont`;
   LazyVim starter copied to `/etc/skel/.config/nvim`; Ptyxis default dconf set
   to `JetBrainsMono Nerd Font Mono 11`.
7. **Removals:** Firefox + firefox-langpacks removed. GNOME Boxes and LibreOffice
   are NOT in Silverblue 45 base, so they are listed in `packages.remove` but
   skipped harmlessly by the build.
8. **GNOME apps added:** gnome-text-editor, gnome-calculator, gnome-calendar,
   gnome-clocks, gnome-weather, gnome-contacts, loupe, papers, gnome-tweaks.
9. **Extensions carried over from workstation:** AppIndicator
   (`appindicatorsupport@rgcjonas.gmail.com`), ArcMenu (`arcmenu@arcmenu.com`),
   Caffeine (`caffeine@patapon.info`), Dash to Panel
   (`dash-to-panel@jderose9.github.com`), GSConnect
   (`gsconnect@andyholmes.github.io`), plus Fedora background-logo. Copied into
   `extensions/gnome-shell/`, installed system-wide and enabled via
   `/etc/dconf/db/distro.d/00-yoga-extensions`. GSConnect was copied from a
   user/local install, so `config.js` paths were fixed to `/usr/share/...`
   (`PACKAGE_DATADIR`, `GSETTINGS_SCHEMA_DIR=/usr/share/glib-2.0/schemas`,
   `PACKAGE_LOCALEDIR`, `GNOME_SHELL_LIBDIR=/usr/lib64`) and the renderer now
   installs its system integration files from `files/gsconnect-system/usr/`
   (D-Bus service, desktop entries, icons, firewalld service), copies the
   GSConnect gschema XML to `/usr/share/glib-2.0/schemas/`, and runs
   `glib-compile-schemas`. Previously GSConnect failed with
   `GLib.FileError: Failed to open file "/usr/local/share/glib-2.0/schemas/gschemas.compiled"`.
10. **Flatpaks:** Flathub remote baked in. `com.mattjakeman.ExtensionManager`
    is declared under `flatpaks.install` in `overlay.yaml`; the build writes
    `/usr/share/flatpak/preinstall.d/yoga.preinstall` and enables a custom
    `/usr/lib/systemd/system/flatpak-preinstall.service` (Fedora's flatpak
    package ships no preinstall unit) which runs `flatpak preinstall -y
    --noninteractive` at boot. First boot needs network; service restarts on
    failure every 30s.
11. **Installer:** `bootc-image-builder` interactive Anaconda installer ISO with
    optional LUKS (`files/iso-config.toml` empty kickstart; `scripts/build-iso.sh`).
    Built locally and in GitHub Actions (`.github/workflows/iso.yml`, pinned to
    `ubuntu-22.04`); verified with full QEMU install incl. LUKS and on the target
    laptop.
12. **Secure Boot:** custom image is unsigned by Fedora; will need Secure Boot
    disabled or custom signing (not decided/done).
13. **Theming:** port of the wallpaper-accent/GTK/Qt/Flatpak/folder-icon/Files
    app icon sync system is complete and verified in the VM.

## Repo layout

```
overlay.yaml                     # single source of truth (edit this, not build/Containerfile)
scripts/render_containerfile.py  # overlay.yaml + repo options -> build/Containerfile
scripts/build.sh                 # render + rootless podman build -> localhost/yoga-silverblue:dev
scripts/overlay-dnf              # package manager-like helper editing overlay.yaml
scripts/build-iso.sh             # rootful bootc-image-builder interactive ISO wrapper
files/iso-config.toml            # empty kickstart -> interactive Anaconda
files/skel/.config/nvim/         # LazyVim starter -> /etc/skel
files/etc/dconf/...              # enabled extensions dconf
files/gsconnect-system/usr/      # GSConnect system D-Bus/desktop/icon/firewalld files
extensions/gnome-shell/          # 5 copied GNOME extensions
rootfs/                          # copied to / inside image (theming service, env, systemd, dconf)
.github/workflows/build.yml      # CI: build/push image -> ghcr.io/c0d3c0r34u5/yoga-silverblue:45
.github/workflows/iso.yml        # CI: build installer ISO artifact + optional split release
build/                           # ignored local build output/VM artifacts
AGENTS.md                        # this file
COMMANDS.md                      # user command cheat sheet (bootc updates + overlay-dnf)
```

## How things work

### Build

```bash
cd ~/Projects/yoga-silverblue
./scripts/build.sh          # renders build/Containerfile + rootless podman build
```

Host requirements: Fedora 45 Workstation, rootless Podman 6.2.1, Python 3 with
PyYAML, kernel 7.3.9-300.fc45.x86_64. Verified container pull/run/build works on
this kernel. Host `kernel-devel-7.3.9-300.fc45` installed; `kernel-headers` is
7.3.3 because that is the latest package Fedora ships (userspace headers).

### overlay.yaml sections

- `image`: base `quay.io/fedora/fedora-silverblue:45`, public GHCR registry/tag.
- `repos`: RPM Fusion free + nonfree, Google Chrome repo.
- `packages.remove` / `packages.install`: RPM lists.
- `apps.chrome` / `apps.opencode` / `apps.nerd_font` / `apps.lazyvim`:
  non-RPM managed components with pinned versions/URLs/SHA256.
- `extensions.enabled`: system GNOME extensions.
- `flatpaks.remotes`: `flathub`; `flatpaks.install` lists
  `com.mattjakeman.ExtensionManager` (first-boot preinstall via systemd service).
- `theming.enabled`: copies `rootfs/` and runs `dconf update`.

### overlay-dnf helper

Located at `scripts/overlay-dnf`, also baked to `/usr/bin/overlay-dnf`.

```bash
overlay-dnf list [--json]
overlay-dnf status
overlay-dnf install <pkg>... [--dry-run] [--no-build] [--push] [--force]
overlay-dnf remove <pkg>...  [--dry-run] [--no-build] [--push] [--force]
overlay-dnf restore <pkg>... [--dry-run] [--no-build] [--push]
overlay-dnf check-update [--json]
overlay-dnf upgrade [--dry-run] [--no-build] [--push]
overlay-dnf update [--apply] [--force]
```

- Edits `overlay.yaml` line-by-line preserving comments/formatting; validates YAML.
- `remove`: if in `packages.install` -> removes from overlay list; else if installed
  on running system -> adds to `packages.remove`; special apps
  (`google-chrome-stable`, `opencode`, `lazyvim`, `nerd-font`) rejected with guidance.
- `check-update`: checks GitHub latest releases for `opencode`
  (`anomalyco/opencode`) and `nerd_font` (`ryanoasis/nerd-fonts`), prints
  current/latest. Uses GitHub API asset `browser_download_url` + `digest` (no download).
- `upgrade`: updates pinned `version`, `url`, `sha256` fields in `overlay.yaml`
  for newer releases.
- `update`: dev host -> local `scripts/build.sh`; bootc host -> `pkexec bootc
  upgrade` (add `--apply` to reboot immediately). Does not edit overlay.yaml and
  on a bootc host works WITHOUT a local repo checkout (dirty check only if a
  local repo is found).
- No local checkout fallback: read-only commands (`list`, `status`,
  `check-update`) fetch `overlay.yaml` from
  `https://raw.githubusercontent.com/C0d3C0r34u5/yoga-silverblue/main/overlay.yaml`
  (override with `YOGA_GITHUB_REPO` / `YOGA_GITHUB_BRANCH`). Editing commands
  (`install`, `remove`, `restore`, `upgrade`) require a local clone and print a
  helpful `git clone` hint if none is found.
- On dev host install/remove/upgrade rebuild local image by default unless
  `--no-build`; on bootc host they edit overlay.yaml and print commit/push +
  update instructions (`--push` commits and pushes).

### CI / updates

- `.github/workflows/build.yml` triggers on pushes to `main` (paths under
  overlay/scripts/files/extensions/rootfs/workflow), `workflow_dispatch`, and
  daily schedule `17 4 * * *` UTC.
- Builds rootless with `redhat-actions/buildah-build@v2` + `push-to-registry@v2`
  on `ubuntu-latest`; pushes tags `45` and commit SHA to
  `ghcr.io/c0d3c0r34u5/yoga-silverblue`. Verified run `50795621579` succeeded
  and image is publicly pullable without creds.
- Actions logs deprecation warnings for v2 actions / Node 20 -> v24; can bump to
  `redhat-actions/*@v3` later.
- Actions updated to node24: `actions/checkout@v5`, `actions/setup-python@v6`,
  `actions/upload-artifact@v6` in `iso.yml`; `redhat-actions/buildah-build@v2`
  and `push-to-registry@v2` still work (bump to v3 optional).
- Base/RPM/Chrome/GitHub CLI updates are picked up on every scheduled/manual/push
  rebuild; pinned OpenCode/Nerd Font require `overlay-dnf upgrade` + commit/push.
- ISO workflow `.github/workflows/iso.yml` runs on `v*` tags or
  `workflow_dispatch` (optional `release_tag`), builds from the published GHCR
  image on `ubuntu-22.04`, uploads `yoga-silverblue-installer-iso` artifact, and
  splits ISO into <2 GiB release parts when releasing. Artifact upload verified
  (run `50835508144`); split-release publishing path still untested.
- `.github/workflows/iso.yml` requires rootful podman overlay storage config
  (bind storage under `/mnt`, `storage.conf`, sqlite DBConfig fix) and podman
  3.4 rejects `--privileged` + `--cap-add=ALL`; `scripts/build-iso.sh` tolerates
  podman exit 127 during cleanup when `install.iso` was produced.
- Ubuntu 26.04 (`ubuntu-latest` at the time) kernel 7 + AppArmor
  `bwrap-userns-restrict` blocks osbuild's nested bwrap mounts; hence pin to
  `ubuntu-22.04`.

### Theming subsystem (ported from Workstation)

- `rootfs/usr/bin/wallpaper-theme-sync`: systemd user daemon watching
  `org.gnome.desktop.interface` color-scheme/accent and background picture URIs.
  - Extracts dominant vivid color via OKLCH from active day/night wallpaper,
    maps to nearest GNOME accent preset (`blue/teal/green/yellow/orange/red/pink/purple/slate`).
  - Uses Pillow first, then GdkPixbuf/glycin fallback for HEIC/AVIF/JXL, then
    ImageMagick. First-time JXL decode can take a few seconds; cached in
    `~/.cache/wallpaper-theme-sync/accent-cache.json`.
  - Sets `accent-color`, `gtk-theme` (`adw-gtk3` / `adw-gtk3-dark`), `icon-theme`
    (`Wallpaper-Folders-<accent>-v2`, generated from Adwaita folder icons +
    recolored `org.gnome.Nautilus.svg`).
  - Writes `~/.config/gtk-3.0/{gtk.css,gtk-dark.css,settings.ini}`,
    `~/.config/gtk-4.0/{gtk.css,settings.ini}`.
  - Writes Qt schemes to `~/.config/{qt6ct,qt5ct}/colors/Wallpaper.conf` and
    configs; uses native distro `qt5ct`/`qt6ct` packages; env
    `/etc/environment.d/90-wallpaper-theming.conf` (`QT_QPA_PLATFORMTHEME=qt5ct`).
  - Copies `/usr/share/themes/adw-gtk3{,-dark}` to `~/.themes` and applies
    `flatpak override --user --filesystem=~/.themes:ro`; writes per-app
    `~/.var/app/<id>/config/gtk-3.0/settings.ini` for GTK3 flatpaks.
- systemd user unit: `rootfs/usr/lib/systemd/user/wallpaper-theme-sync.service`,
  enabled globally via symlink
  `rootfs/etc/systemd/user/default.target.wants/wallpaper-theme-sync.service`.
- dconf distro defaults:
  - `files/etc/dconf/db/distro.d/00-yoga-extensions` (extensions)
  - `rootfs/etc/dconf/db/distro.d/10-yoga-theming` (Ptyxis font)
- Verified in QEMU VM via SSH: service active; light/day -> adw-gtk3/yellow/
  `Wallpaper-Folders-yellow-v2`; dark/night -> adw-gtk3-dark/blue/
  `Wallpaper-Folders-blue-v2`; Qt configs, ~/.themes, flatpak override generated.

## Important gotchas encountered

- **Chrome RPM `/opt` error:** Silverblue base has `/opt -> var/opt` and
  `/var/opt` doesn't exist in image; Chrome RPM fails unpacking. Fix in
  renderer: `RUN rm -f /opt && mkdir -p /opt` before `dnf install google-chrome-stable`.
- **`/usr/local` symlink:** `/usr/local -> ../var/usrlocal` is missing in base
  container; install custom binaries under `/usr/bin` (OpenCode is `/usr/bin/opencode`).
- **RPM Fusion ffmpeg conflict:** base has `ffmpeg-free`; install full packages
  with `--allowerasing` to swap `*-free` libs. Exclude `*.i686` via
  `'--setopt=exclude=*.i686'`.
- **Skip `mesa-vulkan-drivers-freeworld`:** conflicts with newer Fedora
  `mesa-vulkan-drivers` and DNF pulled i686; use Fedora RADV + RPM Fusion
  `mesa-va-drivers-freeworld`. No `mesa-vdpau-drivers-freeworld` in F45.
- **bootc lint:** clean `/var/cache/{libdnf5,dnf,fontconfig,ldconfig}`,
  `/var/lib/dnf`, `/var/log/dnf*`, `/run/dnf`, `/tmp/*` before
  `bootc container lint`; do not `rm -rf /run/*` (busy `/run/secrets`,
  `/run/systemd/resolve`). Current build passes 14 checks.
- **Rootless bootc-image-builder refuses:** must run rootful via `pkexec`.
  With rootless local image, push to a local registry first:
  ```bash
  podman run -d --name yoga-registry -p 127.0.0.1:5000:5000 docker.io/library/registry:2
  podman tag localhost/yoga-silverblue:dev localhost:5000/yoga-silverblue:dev
  podman push --tls-verify=false localhost:5000/yoga-silverblue:dev
  pkexec bash -c 'podman pull --tls-verify=false localhost:5000/yoga-silverblue:dev; podman run --rm --privileged --security-opt label=type:unconfined_t --network host -v /home/brett/Projects/yoga-silverblue/build/qcow2:/output:Z -v /var/lib/containers/storage:/var/lib/containers/storage quay.io/centos-bootc/bootc-image-builder:latest build localhost:5000/yoga-silverblue:dev --type qcow2 --rootfs btrfs --output /output --chown 1000:1000'
  ```
  Must pass `--rootfs btrfs` (default failed: `missing required info: DefaultRootFs`).
  Also `pkexec` pops a GUI password dialog; user can type sudo password.
- **QEMU boot test:** booted qcow2 with QEMU 11.1.3, KVM, OVMF (`/usr/share/edk2/ovmf/OVMF_CODE.fd` + copy of `OVMF_VARS.fd`), `-vga virtio -display none -monitor unix:...`; screendump via monitor socket, convert PPM with ImageMagick; serial log shows full boot because Image Builder adds `console=tty0 console=ttyS0`. First boot reaches GNOME Initial Setup; test image with temporary user + GDM autologin + sshd reaches GNOME desktop and allows SSH theming checks. Temporary test identity must never go into repo/final image.
- **GNOME Software:** included in base (`gnome-software-51.1`, `gnome-software-rpm-ostree`, plugins flatpak/rpm-ostree/fwupd/dnf5; rpm-ostree + bootc + fwupd present). Flathub remote file baked. Verified in VM: Installed/Explore/Updates pages work (Updates reports Up to Date); click-through GUI Flatpak install of Flatseal (`com.github.tchx84.Flatseal 2.4.1`) succeeded from Fedora remote. First launch may prompt about third-party repos; source dropdown lets you choose Fedora Linux vs Flathub. Not for arbitrary host RPM installs (use `overlay-dnf` + image rebuild).
- **Installer ISO `anaconda-iso`:** WITHOUT a custom kickstart config it performs an automated kickstart install (`/osbuild.ks`: `autopart --nohome --type=btrfs`, `reboot --eject`, root locked, no user, no LUKS) and its post script runs `bootc switch --mutate-in-place --transport registry <image-ref>` — not interactive, and with a local-registry ref it would track `localhost:5000/...`. To get an **interactive Anaconda installer**, mount a `config.toml` containing:
  ```toml
  [customizations.installer.kickstart]
  contents = ""
  ```
  at `/config.toml` (repo file `files/iso-config.toml`). bootc-image-builder then generates only `ostreecontainer --url=/run/install/repo/container --transport=oci` plus `%post bootc switch ... ghcr.io/c0d3c0r34u5/yoga-silverblue:45`, and Anaconda opens the interactive Installation Summary. Verified QEMU screenshot: Installation Destination, Network & Host Name, Root Account, User Creation; storage spoke has "Encrypt my data" LUKS checkbox. `--type bootc-installer` failed without `--installer-payload-ref` (`no installer payload bootc ref set`). Must pass `--rootfs btrfs`.
- **Flatpak preinstall:** Fedora's `flatpak` package does NOT ship a `flatpak-preinstall.service`. We added `rootfs/usr/lib/systemd/system/flatpak-preinstall.service` (Type=simple, runs `/usr/bin/flatpak preinstall -y --noninteractive`, restart on failure every 30s) + symlink in `/etc/systemd/system/multi-user.target.wants/`. Renderer writes `/usr/share/flatpak/preinstall.d/yoga.preinstall` from `flatpaks.install` in overlay.yaml. `flatpak preinstall -y --noninteractive` in the built container succeeded and `flatpak list --system --app` showed `com.mattjakeman.ExtensionManager 0.7.0 flathub` (bwrap/dconf warnings harmless in container). First boot needs network.

## Current status / milestones

- Milestone 1 (image with packages/apps/extensions): **done**, boots in QEMU VM.
- Milestone 2 (theming port): **done**, verified in VM light/dark + day/night accent.
- Milestone 3 (automation + installer):
  - GitHub Actions image build/push: **done** (public GHCR image; latest verified runs `50959807146` and `50963794019` succeeded; latest image includes `git`, `gh`, updated `overlay-dnf`, and GSConnect system-install fix).
  - Daily scheduled rebuild: **done** (`17 4 * * *` UTC).
  - `overlay-dnf` with list/install/remove/restore/status/update/check-update/upgrade: **done**; read-only commands fetch `overlay.yaml` from GitHub when no local repo exists, and `overlay-dnf update` on a bootc host works without a local clone. Editing commands require a clone and print a `git clone` hint.
  - `git` and GitHub CLI (`gh`) added to `packages.install` in `overlay.yaml` (commit `ae9ab42`).
  - Extension Manager Flatpak preinstall declaration + custom `flatpak-preinstall.service`: **done**; verified in booted VM — service ran on first boot, installed `org.gnome.Platform/51` runtimes + `com.mattjakeman.ExtensionManager 0.7.0` from Flathub (took ~1m30s on VM network), desktop file exported, service exited 0.
  - Interactive installer ISO (`anaconda-iso` + `files/iso-config.toml`, built via `scripts/build-iso.sh`): **built and booted in QEMU**; reached interactive Anaconda Installation Summary and confirmed storage spoke has "Encrypt my data" LUKS checkbox. Local output was `build/iso-interactive/bootiso/install.iso` (~4.6 GB; dev `build/` was cleaned and regenerates on build).
  - GitHub Actions ISO workflow (`.github/workflows/iso.yml`): **DONE** — run `50835508144` succeeded; built interactive ISO from GHCR image and uploaded `yoga-silverblue-installer-iso` artifact (4,557,337,110 bytes) + `SHA256SUMS` (artifact ID `17454151107`, 14-day retention). Release split-part path (`workflow_dispatch` `release_tag` / `v*` tag) still untested. Key CI findings: GitHub `ubuntu-latest` moved to Ubuntu 26.04 (kernel 7 + AppArmor `bwrap-userns-restrict`) which blocks osbuild's nested bwrap mounts (`/run/osbuild/tree/dev: permission denied`) even in a privileged container; pin ISO job to `ubuntu-22.04` (podman 3.4 rejects `--privileged` + `--cap-add=ALL`; requires rootful overlay storage fix + storage bind on `/mnt`); `scripts/build-iso.sh` tolerates a podman exit-127 cleanup error after the ISO is successfully produced. Actions bumped to node24 (`checkout@v5`, `setup-python@v6`, `upload-artifact@v6`).
  - Full QEMU install-from-ISO incl. LUKS: **DONE**. Booted interactive ISO, selected "Encrypt my data" with passphrase, created admin user `brett`, installed to 30G virtio disk, rebooted without ISO; LUKS prompt appeared and unlocked; GDM login worked; GNOME desktop loaded with dash-to-panel/ArcMenu, gold/yellow wallpaper-derived folder/Files icons, theming service active, Extension Manager already preinstalled (flatpak list shows com.mattjakeman.ExtensionManager 0.7.0 system), GNOME Software launched with Installed/Explore/Updates pages (Updates: "Up to Date, Last checked: Just now"; Installed lists Extension Manager + our added system apps). Test credentials were VM-only, never in repo/image.
  - Verify GNOME Software: **done** — launches, shows Flathub/Explore content, Installed page lists Flatpak + system apps, Updates check works and reports Up to Date. Click-through GUI Flatpak install tested: searched Flatseal, clicked Install, Software pulled Fedora Flatpak runtime deps and installed `com.github.tchx84.Flatseal 2.4.1` (origin fedora), button changed to Open; `flatpak list` confirmed. Third-party repo prompt can appear; Flathub remote itself is already configured. Source dropdown on app page allows choosing Fedora Linux vs Flathub.
  - **Real hardware (Lenovo Yoga Pro 14 ASP9):** installed from the CI-built interactive ISO with LUKS. GNOME desktop, Chrome, apps, extensions, Extension Manager, gh/git and overlay-dnf all present. GSConnect initially errored with `GLib.FileError: Failed to open file "/usr/local/share/glib-2.0/schemas/gschemas.compiled"`; fixed in commit `8eb4d93` (system paths + schema/D-Bus/desktop/icon install); user confirmed after `bootc upgrade` that GSConnect starts.
  - **Dev host cleanup:** local Podman images, duplicate CI/local ISOs and caches removed; one verified CI installer ISO kept at `~/Downloads/bootiso/install.iso`. Local `build/` output removed (regenerated on build).

## Next recommended steps

1. Test the untested ISO release path: `gh workflow run iso.yml -f release_tag=v0.1.0`
   and verify split-part upload/reassembly/checksums on a GitHub Release.
2. Real-hardware checks on the laptop over time: suspend/resume, Wi-Fi/Bluetooth,
   VA-API codecs (`vainfo`), audio/pipewire, firmware updates via GNOME Software.
3. Optional: configure `gh auth login` on the laptop if package edits/pushes from
   the laptop are wanted (not required for updates or read-only `overlay-dnf`).
4. Consider bumping actions (`redhat-actions/buildah-build@v3`, `push-to-registry@v3`).
5. Optional later: live ISO via `image-builder` `bootc-generic-iso` (not supported
   by bootc-image-builder; needs `dracut-live` + live config); Secure Boot signing;
   automated OpenCode pin updates.
