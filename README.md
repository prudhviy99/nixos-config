# nixos-config

NixOS 26.11 + Home Manager + Hyprland 0.57 in one flake. The desktop is
minimal and fast: **Kanagawa accents on pure black**, JetBrains Mono, a quiet
pill bar, and TUIs for everything. It's built for focused backend work and
interview prep.

Hosts: `t14s` (ThinkPad T14s Gen 1, this laptop), `t14g3`, `t14g3p`, `desktop`.
The flake output name must equal the machine's `networking.hostName`.

## Layout

```
flake.nix               inputs: nixpkgs 26.11, unstable, home-manager, stylix, codex
hosts/<name>/           per machine: hardware, power, GPU, lid, idle (DPMS/suspend)
modules/                system (NixOS), shared
  core.nix              boot, nix + nh, network, audio, bluetooth, user, docker, mullvad
  desktop.nix           Hyprland (UWSM), greetd/tuigreet, Plymouth, PAM, keyring
  theme.nix             Stylix: Kanagawa for GTK/Qt apps, cursor, fonts, console
  fonts.nix · zram.nix · overlays.nix (AI CLIs from unstable + ./pkgs)
pkgs/                   claude-desktop, grok-bot (pinned by hash)
home/
  desktop/default.nix   bar service · mako · hyprlock · hypridle
  desktop/shell/        Quickshell bar: Theme.qml (colors), Bar.qml (plugin list), plugins/, components/
  desktop/rofi/         launcher + menu theme (Kanagawa on black)
  desktop/scripts.nix   menus (power, Wi-Fi, Bluetooth, …), OSD, focus timer, DND, screenshot/record
  desktop/hypr/         hyprland.lua (look, animations, keybinds) · clamshell.sh
  apps.nix · ai.nix · shell.nix · ghostty.nix · tmux.nix · git.nix · nvim.nix
```

Pieces of the desktop:

| Piece | Tool |
| --- | --- |
| Bar | Quickshell (`home/desktop/shell/`): workspaces, media, weather, clock + calendar, focus timer, agents, Bluetooth, Wi-Fi, sound, battery + brightness, DND, tray. Each is a plugin in `shell/plugins/` with its own drop-down panel; `shell/Bar.qml` lists which plugins load and in what order |
| Launcher and all menus | rofi, one shared theme in `home/desktop/rofi/` (launcher, power, Wi-Fi, Bluetooth, clipboard, AI, wallpaper, keys) |
| Notifications and volume/brightness OSD | mako |
| Lock / idle | hyprlock (fingerprint or password) / hypridle: dim at 4 min, lock at 5, screen off at 5.5, suspend at 15 |
| Wi-Fi / Bluetooth / sound | bar panels (click the icon, or Super+Ctrl+W / B / A); rofi versions `menu-wifi` / `menu-bluetooth` remain as fallbacks |
| Wallpaper | pure black (no daemon). `Super + Shift + W` picks an image from `~/Pictures/wallpapers` |

The palette lives at the top of `home/desktop/default.nix` (`c = { … }`).

## Keybindings

`Super + /` opens the full cheatsheet (generated from `hyprland.lua`).

| Keys | Action |
| --- | --- |
| Super + Enter / Alt + Enter | Ghostty / Ghostty in tmux "Work" |
| Super + Space | App launcher |
| Super + S | Scratch terminal (drop-down, keeps running) |
| Super + Ctrl + F | Focus timer: 25 min with notifications paused, then a break (click the timer for 50 / 90 min sessions and today's total) |
| Super + C / Super + I | Calendar / AI agents panel (running Claude, Codex, Grok sessions; start one in a recent project) |
| Super + N | Do not disturb |
| Super + Z | Zen mode (no gaps, borders or bar) |
| Super + A | AI apps |
| Super + Ctrl + W / B / A | Wi-Fi / Bluetooth / audio mixer |
| Super + Ctrl + V | Clipboard history |
| Super + Esc / Super + Ctrl + L | Power menu / lock |
| Super + W / T / F | Close / float / fullscreen |
| Super + H J K L (or arrows) | Focus. Add Shift to swap, Alt to resize |
| Super + 1…0 / Shift + 1…0 | Workspace / move window |
| Super + , / Shift + , | Dismiss notification / all |
| Print / Super + Print | Screenshot region / region with annotation |
| Super + Shift + R | Record region (press again to stop) |

## Dev and interview tools

In the terminal: `lazygit`, `lazydocker`, `k9s`, `posting` (API client), `xh`
(HTTP), `lazysql` and `pgcli` (databases), `leetcode` (pick, test and submit
problems), `hyperfine`, `btop`, `yazi`. There's also Neovim (LazyVim, Kanagawa),
Zed, VS Code, IntelliJ, and Obsidian for notes.

## Day-to-day commands

| Command | What it does |
| --- | --- |
| `rebuild` | `nh os switch`: build and activate, showing a package diff |
| `upgrade` | `nh os switch --update`: update all inputs, then build and switch |
| `update` | refresh `flake.lock` only |
| `cleanup` | delete old generations (keeps the newest 5 and anything < 14 days) |

Changes to the bar, notifications or Hyprland apply on the next login. To
reload one without logging out: `systemctl --user restart quickshell` (or
`mako`), or `hyprctl reload`.

**Adding a bar plugin:** create `home/desktop/shell/plugins/Name.qml` (copy a
small one like `Dnd.qml`; wrap a panel in `Popout { name: "name" … }` to get a
drop-down), add `Name { screenName: bar.screenName }` to `Bar.qml`, then
`rebuild`. Colors and sizes live in `shell/Theme.qml`. For live editing:
`qs -p ~/nixos-config/home/desktop/shell` reloads on every save.

## Updating

```sh
cd ~/nixos-config
upgrade                          # nix flake update + nh os switch
git commit -am "flake update"    # once it works
```

If something breaks, `git checkout flake.lock && rebuild`. If it won't boot,
hold Space at power-on and pick the previous generation.
**New NixOS release:** change `nixos-26.11` and the two `release-26.11` URLs in
`flake.nix`, then run `upgrade`. Never change `system.stateVersion` or
`home.stateVersion`.

**Pinned apps** (`pkgs/claude-desktop.nix`, `pkgs/grok-bot.nix`): bump
`version`, set `hash = lib.fakeHash;`, run `rebuild`, then paste the hash from
the error.

```sh
curl -s https://downloads.claude.ai/claude-desktop/apt/stable/dists/stable/main/binary-amd64/Packages | grep -m1 '^Version'
curl -fsSL https://api2.cursor.sh/updates/api/download/stable/linux-x64/sand | jq '{version,downloadUrl}'
```

## First-time setup

```sh
fprintd-enroll                       # fingerprint for sudo + lock screen
fwupdmgr refresh && fwupdmgr update  # Lenovo firmware
gh auth login                        # git credentials
leetcode data                        # then set your LeetCode cookies in ~/.leetcode/leetcode.toml
```

## Notes

- **Black side bars (fixed):** the old config forced `1920x1200` on a
  `1920x1080` panel. The panel now uses its preferred EDID mode.
- **Installer account:** `luger` was removed. Its home is archived (root-only)
  in `/var/backups/t14s-before-26.11/`.
- **Lid:** undocked, logind suspends on lid close. Docked, `clamshell.sh`
  turns the panel off. `Super + Ctrl + D` forces it back on.
