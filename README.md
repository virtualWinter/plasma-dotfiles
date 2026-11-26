# Plasma desktop dotfiles

Version-controlled copy of this KDE Plasma 6 desktop: theme, colors, panels,
window decorations, icon/cursor packs, Konsole profile, and the custom
plasmoids. Includes a restore script for a fresh machine.

## What is captured

| Area | Details |
| --- | --- |
| Plasma theme | `Utterly-Round-Solid-Slim` (plus `Utterly-Round`, `Utterly-Round-Solid`) |
| Window decoration | `Utterly-Round-Dark-Solid` Aurorae (all four variants) |
| Color scheme | `MateriaDarkGraphite` (plus the other installed schemes) |
| Icons | `BigSur-black`, `BigSur-black-dark` |
| Cursors | `WhiteSur-cursors` |
| Console | Konsole profile `Profile 1` + `MateriaDarkGraphite` scheme |
| Plasmoids | Kpple Menu, Plasma Flex Hub, AppBay panel |
| Layout | `plasma-org.kde.plasma.desktop-appletsrc` and panel geometry from `plasmashellrc` |
| CLI | OpenCode theme (`system`) |
| Kvantum | Generated `Utterly-*` themes (engine must be installed separately) |

Not captured: credentials, browser/session data, app-specific databases,
monitor serials/UUIDs, wallpaper files, and shell migration state.

## Layout

```
desktop.py      capture / install tool
files/          current snapshot (config + data trees)
packs/          icon and cursor themes as .tar.xz
```

`files/` uses `@@DATA@@` / `@@DATA_URI@@` placeholders in the panel layout so
paths are rewritten to the new home directory. The activity ID is stored as
`@@ACTIVITY@@` and filled from the destination machine.

## Requirements on the new system

```sh
sudo pacman -S plasma-desktop konsole kvantum
```

Widgets used by the layout (AppGrid is not packaged here):

- `com.github.edmogeor.kppleMenu` — bundled in this repo
- `Plasma.Flex.Hub` — bundled in this repo
- `Plasma.AppBay` — bundled, but the AppGrid panel widget is **not**:
  install `plasma6-applets-appgrid` from the AUR
- System tray / appmenu / clocks come with `plasma-desktop`

## Restore on a new machine

1. Log into Plasma once so `~/.config` and the activity exist, then log out.
2. Switch to a TTY (`Ctrl+Alt+F3`) and log in there. Plasma must not be
   running, otherwise it rewrites the panel layout on shutdown.
3. Clone this repo and run:

```sh
git clone <this-repo-url> ~/plasma-dotfiles
cd ~/plasma-dotfiles
./desktop.py install --dry-run   # shows what will be replaced
./desktop.py install
```

An automatic timestamped backup of everything replaced is printed and kept
under `~/plasma-restore-<date>-*`. Log back into Plasma afterwards.

If you need to run it inside a Plasma session anyway, quit Plasma first:

```sh
systemctl --user stop plasma-plasmashell.service
./desktop.py install
systemctl --user start plasma-plasmashell.service
```

## Updating the snapshot

After changing the desktop (theme, panel layout, colors, Konsole profile):

```sh
cd ~/plasma-dotfiles
./desktop.py capture
git add -A
git commit -m "Update desktop snapshot"
```

`capture` stages the new snapshot first and only then replaces `files/` and
`packs/`, so a missing source file never leaves a half-written snapshot.
