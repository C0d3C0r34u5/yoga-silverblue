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
- [x] Flathub remote configured (no Flatpaks preinstalled)
- [x] Boot the built image in QEMU/KVM (GNOME desktop reached)

**Milestone 2 — theming port**

- [x] Port the wallpaper-derived accent color, folder/Files icon recoloring,
      GTK3/GTK4 CSS, Qt5/Qt6 palettes, Flatpak theming and systemd user service
      into the image (verified in the QEMU VM: light/dark toggle, day/night
      accent switching, generated icon themes and Qt palettes)

**Milestone 3 — installer ISO + automation**

- [ ] `bootc-image-builder` installer ISO (interactive Anaconda, LUKS optional)
- [ ] GitHub Actions image build/push to GHCR and ISO release artifact
- [ ] `overlay-dnf` host helper (edit `overlay.yaml`, rebuild, reboot)

## Layout

```
overlay.yaml                     # single source of truth for image contents
scripts/render_containerfile.py  # overlay.yaml -> build/Containerfile
scripts/build.sh                 # render + podman build
files/skel/                      # copied to /etc/skel (Neovim/LazyVim starter, ...)
files/etc/dconf/...              # system dconf defaults (enabled extensions)
extensions/gnome-shell/          # GNOME extensions baked system-wide
build/                           # generated/ignored build outputs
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
- `theming.enabled`: milestone 2 toggle

## What's baked in so far

- **Base:** `quay.io/fedora/fedora-silverblue:45` (bootc, kernel 7.3.9)
- **Removed:** Firefox (`firefox`, `firefox-langpacks`); GNOME Boxes and LibreOffice
  were not present in the Silverblue 45 base
- **GNOME apps:** Text Editor, Calculator, Calendar, Clocks, Weather, Contacts,
  Loupe (Image Viewer), Papers, GNOME Tweaks
- **Containers/theming packages:** `distrobox`, `adw-gtk3-theme`, `qt5ct`, `qt6ct`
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
- **Flatpak:** Flathub remote only; no preinstalled Flatpaks yet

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
