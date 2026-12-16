# Personal Config Files

Just a collection of config files so I never have to regenerate this shit again.

This repo replicates my **Omarchy** desktop (look, feel, keybindings, and main
software choices) on a fresh install. It holds only what I changed from
Omarchy's defaults, so Omarchy updates can keep improving everything else.

## New machine

```bash
gh repo clone xuancongwen/config_files ~/Development/config_files
cd ~/Development/config_files
./install.sh --dry-run   # preview
./install.sh             # asks before each optional step (--yes to accept all)
```

Then log out and back in.

`install.sh` is safe to re-run. Before replacing an existing file that differs
from the repo copy, it backs it up as `<file>.bak.<timestamp>`.

## What it sets up

**Software choices** (via `omarchy install …` / `omarchy default …`)

| Role          | Choice                                       |
| ------------- | -------------------------------------------- |
| Terminal      | Ghostty                                      |
| Browser       | Brave                                        |
| Editor        | Neovim (LazyVim)                             |
| Coding agent  | Claude Code (`~/.config/omarchy/defaults/agent`) |
| Theme         | Ethereal, `2-meadow.jpg` background          |
| Optional      | Steam, Dropbox, Tailscale, Omamail app and bar plugin |

**Packages**: `packages/*.txt`, one group per file. You get a y/N for each
group. `aur.txt` goes through `omarchy pkg aur add`, everything else through
`omarchy pkg add`.

**Config** (`home/` mirrors `$HOME`):

| File | What |
| ---- | ---- |
| `.config/hypr/looknfeel.lua` | Scrolling layout, 2px gaps, 4px borders, rounding 6, all windows fully opaque |
| `.config/hypr/input.lua` | Caps Lock → Ctrl, fast key repeat (40/250), flat mouse accel, clickfinger touchpad |
| `.config/hypr/bindings.lua` | Super+B → browser, Super+M → Omamail (replaces minimize), Super+N → Obsidian; Ctrl+Super+X → toggle dictation; unbinds the Super+Shift web-app/app launchers I don't use |
| `.config/hypr/hyprland.lua` | Stock, plus puts `~/.local/share/omarchy-overrides/bin` first on PATH |
| `.local/share/omarchy-overrides/bin/omarchy-screensaver` | Screensaver override: endless Matrix rain |
| `.config/omarchy/shell.json` | Bar layout: omamail, Tailscale, Dropbox widgets, battery %, indicators beside the clock always shown; dock off; lock after 5 min, idle screensaver off |
| `.config/omarchy/branding/` | Custom About logo and screensaver text |
| `.config/ghostty/config` | Catppuccin Macchiato on true black, Cascadia Code NF 10pt Medium, padding 8 |
| `.config/tmux/tmux.conf` | Omarchy tmux, plus Alt+h/j/k/l pane navigation and OSC 52 clipboard |
| `.config/herdr/config.toml` | Onboarding off, symbol status indicators |
| `.config/nvim/` | Relative line numbers and format-on-save on; no neo-tree extra |
| `.config/mise/config.toml` | node, rust, bun, gh, claude, codex, gemini, pi |
| `.config/bash/personal.bash` | `vim=nvim`, per-host SSH background colors, mise-aware self-update wrappers. Sourced from `~/.bashrc` |
| `.gitconfig`, `.XCompose` | Git identity and aliases; Compose shortcuts for name/email |
| `.config/wireplumber/wireplumber.conf.d/pupgsis-t12-soft-volume.conf` | PUPGSIS T12 only: software volume (see below) |

**Manual step after install**: in Omamail, Settings → Default mail client →
Set as default. It makes Omamail open `mailto:` links and appends a managed
block to `bindings.lua` for Super+Shift+E (open) and Super+Shift+Alt+E (new
message). Leave that block in when capturing.

**Device-specific fixes** (`system/` mirrors `/`, installed with sudo after a y/N):

These match one piece of hardware each and do nothing on a machine without it.

- **Mvsilicon PUPGSIS T12** (XLR mic + audio out interface on the KVM; shows
  up as USB `1235:0003`, the ID of a Novation RemoteSL, so some tools call it
  "RemoteSL + ZeroSL"). Its USB volume control misreports its range (4096
  steps as 0 to +16 dB), so Linux leaves the hardware playback level at 0 and
  nothing is audible even with the system volume up. Two parts:
  - `system/etc/udev/rules.d/90-pupgsis-t12-volume.rules` raises the hardware
    level to full every time it connects, including each KVM switch.
  - The WirePlumber rule above makes PipeWire use software volume for it, so
    changing the volume never pushes the hardware level back to 0.

  Check it: `amixer -c T12 cget numid=4` should print `values=4096,4096`.

- **HKC G2741L monitor** (4K 160 Hz, FreeSync Premium). Its EDID is version
  1.3 with the 48-160 Hz range marked "default GTF" and no continuous-frequency
  flag, so the Linux AMD driver finds no FreeSync range over DisplayPort
  (`vrr_range` 0-0, `vrrCapable: no`) even with FreeSync on in the monitor's
  menu. Windows reads it from AMD's own EDID block, so it works there.
  `system/usr/lib/firmware/edid/hkc-g2741l-freesync.bin` is the monitor's own
  EDID with five bytes changed: version 1.4, "range limits only", continuous
  frequency, 10-bit DisplayPort input, and the checksum. `install.sh` installs
  it only when a G2741L is connected, on the port it is plugged into, adds it
  to the initramfs (`system/etc/mkinitcpio.conf.d/edid-hkc-g2741l.conf`) and
  sets the `edid` kernel parameter group.
  - Check it: `hyprctl monitors | grep vrrCapable` should print `yes`.
  - Undo: `sudo omarchy-boot-cmdline unset edid && sudo omarchy-boot-rebuild`.

## Keeping it in sync

After changing something on a machine (by hand or through Omarchy's menus):

```bash
scripts/capture.sh   # copies the live files back into home/ and shows git diff --stat
git diff             # review: drop anything machine-specific
git commit -am "…" && git push
```

## What's left out (machine-specific)

On purpose, these are not in the repo. They belong to the ASUS ROG laptop
(AMD iGPU + NVIDIA dGPU):

- `hypr/monitors.lua`: monitor layout, dGPU render selection, `GDK_SCALE=1`.
  Configure per machine (`hyprctl monitors all`).
- Koorui monitor wake binding (`koorui-wake`), Brave/Chromium NVIDIA/VA-API flags,
  the `~/.local/bin/brave` wrapper.
- Packages: CUDA/cuDNN, `ggml-cuda`, `nvidia-prime`, `supergfxctl`, `switcheroo-control`,
  `rog-control-center`, GRUB/os-prober/sbctl/efibootmgr, microcode.
- Voxtype config (pinned to GPU #1, post-processes through a local dev checkout).
- btop (only version churn), Claude Code settings.
