# Plasma desktop dotfiles

![Desktop preview](assets/preview.png)

Version-controlled copy of this KDE Plasma 6 desktop: every installed theme,
icon and cursor pack, widget, panel layout, color scheme and terminal profile.
Includes a bash restore script for a fresh machine.

## What is captured

Everything user-level that makes up the desktop, not a curated subset:

| Area | Contents |
| --- | --- |
| Plasma themes | Every theme in `~/.local/share/plasma/desktoptheme` (`Utterly-Round`, `-Solid`, `-Solid-Slim`, and anything added later) |
| Window decorations | Every Aurorae theme (`Utterly-Round-*`, `MacSequoia-*`, …) |
| Widgets | Every plasmoid in `~/.local/share/plasma/plasmoids` (Kpple Menu, Plasma Flex Hub, AppBay) |
| Look & feel | `plasma/look-and-feel`, `layout-templates`, `wallpapers`, `ksplash` if present |
| Icons | Every theme and loose icon in `~/.local/share/icons` plus `~/.icons` |
| Cursors | Every theme in `~/.icons` / `~/.local/share/icons` |
| Fonts & sounds | `~/.local/share/fonts`, `~/.local/share/sounds` if present |
| Color schemes | Every `.colors` file in `~/.local/share/color-schemes` |
| Konsole | Every profile and color scheme in `~/.local/share/konsole` |
| Kvantum | Every theme in `~/.config/Kvantum` + `kvantum.kvconfig` |
| GTK | `~/.config/gtk-3.0`, `~/.config/gtk-4.0` (CSS, assets, settings) |
| btop | `~/.config/btop` (config + terminal-palette theme) |
| Zen Browser | Default profile `user.js` + `chrome/*.css` (chrome colors, traffic-light controls, hidden Space header, downloads button instead of Library) |
| Discord | Vencord theme `plasma-dark.theme.css` plus the enabled-theme and window options; plugin settings are not captured |
| OpenCode | All CLI themes and the active `theme` setting |
| Layout | `plasma-org.kde.plasma.desktop-appletsrc` and panel geometry from `plasmashellrc` |

Not captured: credentials, browser/session data, app databases, monitor
serials/UUIDs, shell migration state, and Trash. The AppGrid widget is a
compiled plugin (not QML) and cannot live in this repo; it is installed as a
package — see below.

## Layout

```
desktop.sh      unified Bash installer, snapshot tool and VS Code launcher
files/          snapshot: config tree, data tree, panel layout, settings.tsv
packs/          icon and cursor themes as .tar.xz + manifest.tsv
```

`files/` stores `@@DATA@@` / `@@DATA_URI@@` placeholders so paths are rewritten
to the new home directory; the activity ID is stored as `@@ACTIVITY@@` and
filled from the destination machine. Pack archives are created with neutral
`0/0` ownership so they do not embed the local username.

## Requirements on the new system

```sh
./desktop.sh deps
```

This installs `plasma-desktop`, `konsole`, `kvantum`, and — through `yay` or
`paru` — `plasma6-applets-appgrid`. If no AUR helper is present it prints the
package names instead. Widgets shipped in this repo (Kpple Menu, Flex Hub,
AppBay) need no extra installation. `jq` is used when available to merge the
OpenCode theme; a plain fallback runs without it.

Discord has no native custom CSS, so its theme needs
[Vencord](https://vencord.dev). Install it separately with the
[Vencord installer](https://github.com/Vencord/Installer) (or `vesktop`,
which bundles Vencord). `desktop.sh install` copies the theme into
`~/.config/Vencord/themes` and merges the captured window options into
`~/.config/Vencord/settings/settings.json`. Enable **Plasma Dark Teal** under
Settings → Vencord → Themes if it is not active yet. Discord updates remove
the patch; re-run the installer and the theme stays in place.

## Restore on a new machine

`./desktop.sh install` also sets up VS Code styling when Arch VS Code
is installed. For **VS Code only**, run `./desktop.sh vscode-setup` inside
your normal desktop session. It installs the CSS, the
[Custom UI Style](https://github.com/subframe7536/vscode-custom-ui-style)
extension, and KDE launcher entries. It merges the settings below into JSON
settings files; for JSONC with comments or trailing commas, merge them manually.
Quit VS Code, reopen from KDE or run `./desktop.sh vscode`, accept the
extension's backup prompt and run
**Custom UI Style: Reload**. Repeat the reload after changing imported CSS
or JS, or after a VS Code update.

```json
{
  "window.titleBarStyle": "custom",
  "window.controlsStyle": "custom",
  "window.customTitleBarVisibility": "auto",
  "custom-ui-style.electron": { "transparent": true, "backgroundColor": "#00000000" },
  "custom-ui-style.external.imports": ["file://${userHome}/.config/Code/plasma-chrome.css"],
  "window.menuStyle": "native",
  "window.menuBarVisibility": "classic"
}
```

The launcher adjusts VS Code's user-local copy so an explicit native menu
can be exported to Plasma's Global Menu widget alongside the custom title bar.

1. Log into Plasma once so `~/.config` and the activity exist, then log out.
2. Switch to a TTY (`Ctrl+Alt+F3`) and log in there. Plasma must not be
   running, otherwise it rewrites the panel layout on shutdown.
3. Clone this repo and run:

```sh
git clone <this-repo-url> ~/plasma-dotfiles
cd ~/plasma-dotfiles
./desktop.sh install --dry-run   # lists what will be replaced
./desktop.sh install
```

An automatic timestamped backup of everything replaced is printed and kept
under `~/plasma-restore-<date>-*`. Missing widget plugins are reported at the
end; install them and log back into Plasma.

If you need to run it inside a Plasma session anyway, stop the shell first:

```sh
systemctl --user stop plasma-plasmashell.service
./desktop.sh install
systemctl --user start plasma-plasmashell.service
```

## Updating the snapshot

After changing the desktop (installing a theme or widget, editing panels,
colors, icons, Konsole, btop, Zen, Discord/Vencord, GTK, Kvantum or OpenCode
themes):

```sh
cd ~/plasma-dotfiles
./desktop.sh capture
git add -A
git commit -m "Update desktop snapshot"
```

`capture` stages the new snapshot first and only then replaces `files/` and
`packs/`, so a missing source directory never leaves a half-written snapshot.
Caches, `*.original` backups, GTK bookmarks and lock files are excluded
automatically.
