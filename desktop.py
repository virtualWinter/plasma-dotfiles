#!/usr/bin/env python3
"""Capture and restore this Plasma 6 desktop's themes, widgets and settings."""
import argparse
import configparser
import fnmatch
import json
import os
import re
import shutil
import subprocess
import tarfile
import tempfile
from datetime import datetime
from pathlib import Path

REPO = Path(__file__).resolve().parent
HOME = Path.home()
CONFIG = Path(os.getenv("XDG_CONFIG_HOME") or HOME / ".config")
DATA = Path(os.getenv("XDG_DATA_HOME") or HOME / ".local/share")
FILES = REPO / "files"
PACKS = REPO / "packs"
MANIFEST = PACKS / "manifest.json"

LAYOUT = "plasma-org.kde.plasma.desktop-appletsrc"

# User-level theme assets. Every child of these directories is captured.
DATA_DIRS = [
    "plasma/desktoptheme",
    "plasma/plasmoids",
    "plasma/look-and-feel",
    "plasma/layout-templates",
    "plasma/wallpapers",
    "aurorae/themes",
    "color-schemes",
    "konsole",
    "wallpapers",
    "ksplash",
    "fonts",
    "sounds",
]

CONFIG_DIRS = [
    "Kvantum",
    "gtk-3.0",
    "gtk-4.0",
]

CONFIG_FILES = [
    "Kvantum/kvantum.kvconfig",
]

SKIP_PATTERNS = ["*.original", "icon-theme.cache", ".git", "__pycache__", "*.lock.*"]
SKIP = shutil.ignore_patterns(*SKIP_PATTERNS)


def skipped(name):
    return any(fnmatch.fnmatch(name, pattern) for pattern in SKIP_PATTERNS)


def cp(src, dst):
    if skipped(src.name):
        return
    dst.parent.mkdir(parents=True, exist_ok=True)
    if src.is_dir() and not src.is_symlink():
        shutil.copytree(src, dst, symlinks=True, ignore=SKIP)
    else:
        shutil.copy2(src, dst, follow_symlinks=False)


def settings():
    """Preference keys that are safe to carry across machines."""
    out = []
    prefs = {
        "kdeglobals": ["Colors:", "ColorEffects:", "General", "Icons", "WM", "KDE"],
        "kwinrc": ["org.kde.kdecoration2"],
        "plasmarc": ["Theme"],
        "kcminputrc": ["Mouse"],
        "konsolerc": ["Desktop Entry"],
    }
    for file, groups in prefs.items():
        c = configparser.RawConfigParser(strict=False)
        c.optionxform = str
        c.read(CONFIG / file)
        for g in c.sections():
            if not any(
                g == p or (p.endswith(":") and g.startswith(p)) for p in groups
            ):
                continue
            for k, v in c[g].items():
                if g == "Mouse" and k not in ("cursorTheme", "cursorSize"):
                    continue
                if file == "konsolerc" and k != "DefaultProfile":
                    continue
                if (
                    file == "kdeglobals"
                    and g == "General"
                    and k
                    not in (
                        "ColorScheme",
                        "font",
                        "fixed",
                        "menuFont",
                        "smallestReadableFont",
                        "toolBarFont",
                    )
                ):
                    continue
                out.append([file, [g], k, v])
    # Only panel geometry/behavior, no monitor UUIDs or shell migration state.
    c = configparser.RawConfigParser(strict=False)
    c.optionxform = str
    c.read(CONFIG / "plasmashellrc")
    for g in c.sections():
        if re.fullmatch(r"PlasmaViews\]\[Panel \d+(?:\]\[Defaults)?", g):
            for k, v in c[g].items():
                out.append(["plasmashellrc", g.split("]["), k, v])
    return out


def icon_sources():
    """Return {pack name: source directory} for both icon roots."""
    found = {}
    for root in (DATA / "icons", HOME / ".icons"):
        if not root.is_dir():
            continue
        for child in sorted(root.iterdir()):
            if child.is_dir() and not child.is_symlink():
                found.setdefault(child.name, child)
    return found


def write_pack(name, src, dest_root, out_dir):
    """Pack one icon/cursor theme with portable symlinks."""

    def portable(member):
        if member.name.endswith("icon-theme.cache"):
            return None
        if member.issym() and member.linkname.startswith("/"):
            marker = f"/{src.name}/"
            if marker in member.linkname:
                rest = member.linkname.split(marker, 1)[1]
                member.linkname = os.path.relpath(
                    f"{src.name}/{rest}", os.path.dirname(member.name)
                )
            else:
                print(f"  warning: unresolved symlink {member.name} -> {member.linkname}")
                return None
        member.uid = member.gid = member.mtime = 0
        member.uname = member.gname = ""
        return member

    target = out_dir / f"{name}.tar.xz"
    with tarfile.open(target, "w:xz", preset=2) as tar:
        tar.add(src, arcname=name, filter=portable)
    return {"name": name, "archive": target.name, "dest": dest_root}


def capture():
    layout_path = CONFIG / LAYOUT
    if not layout_path.exists():
        raise SystemExit(f"Missing {layout_path}")

    # Stage everything first so a failure never leaves a half-written snapshot.
    with tempfile.TemporaryDirectory(dir=REPO) as td:
        stage = Path(td)
        files = stage / "files"
        packs = stage / "packs"
        packs.mkdir()
        manifest = []
        copied = 0

        for rel in DATA_DIRS:
            root = DATA / rel
            if root.is_dir():
                cp(root, files / "data" / rel)
                copied += 1

        for rel in CONFIG_DIRS:
            root = CONFIG / rel
            if root.is_dir():
                cp(root, files / "config" / rel)
                copied += 1
        for rel in CONFIG_FILES:
            if (CONFIG / rel).is_file():
                cp(CONFIG / rel, files / "config" / rel)
                copied += 1

        # Loose icon files (e.g. custom launcher images) stay as plain files.
        icons_root = DATA / "icons"
        if icons_root.is_dir():
            for child in sorted(icons_root.iterdir()):
                if child.is_file() or child.is_symlink():
                    cp(child, files / "data/icons" / child.name)
                    copied += 1

        for name, src in icon_sources().items():
            manifest.append(write_pack(name, src, "icons", packs))

        # OpenCode themes live in config; keep the active theme separately.
        themes = CONFIG / "opencode" / "themes"
        if themes.is_dir():
            for child in sorted(themes.iterdir()):
                if child.is_file():
                    cp(child, files / "config/opencode/themes" / child.name)
                    copied += 1
        cli = CONFIG / "opencode" / "cli.json"
        if cli.exists():
            try:
                theme = json.loads(cli.read_text()).get("theme", {})
            except json.JSONDecodeError:
                theme = {}
            (files / "cli-theme.json").write_text(
                json.dumps(theme, indent=2) + "\n"
            )

        (files / "settings.json").write_text(json.dumps(settings(), indent=2) + "\n")

        text = layout_path.read_text()
        text = text.replace(DATA.as_uri(), "@@DATA_URI@@").replace(str(DATA), "@@DATA@@")
        text = re.sub(
            r"^(knownApps|recentApps|launchCounts|screenMapping|itemsOnDisabledScreens|ItemGeometries[^=]*)=.*\n",
            "",
            text,
            flags=re.M,
        )
        text = re.sub(r"^activityId=.+$", "activityId=@@ACTIVITY@@", text, flags=re.M)
        (files / LAYOUT).write_text(text)

        (packs / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")

        if FILES.exists():
            shutil.rmtree(FILES)
        if PACKS.exists():
            shutil.rmtree(PACKS)
        shutil.move(str(files), FILES)
        shutil.move(str(packs), PACKS)

    print(f"Captured {copied} asset entries and {len(manifest)} icon/cursor packs.")


def install(dry):
    if not shutil.which("kwriteconfig6"):
        raise SystemExit("Install KDE Plasma 6 first.")

    sources = []
    for root, target in ((FILES / "config", CONFIG), (FILES / "data", DATA)):
        if not root.exists():
            continue
        sources += [
            (p, target / p.relative_to(root))
            for p in root.rglob("*")
            if p.is_file() or p.is_symlink()
        ]
    prefs = json.loads((FILES / "settings.json").read_text())
    text = (
        (FILES / LAYOUT)
        .read_text()
        .replace("@@DATA_URI@@", DATA.as_uri())
        .replace("@@DATA@@", str(DATA))
    )
    manifest = (
        json.loads(MANIFEST.read_text()) if MANIFEST.exists() else []
    )

    cli = CONFIG / "opencode/cli.json"
    cfg = json.loads(cli.read_text()) if cli.exists() else {
        "$schema": "https://opencode.ai/v2/cli.json"
    }
    cfg["theme"] = json.loads((FILES / "cli-theme.json").read_text())

    print(
        f"{len(sources)} asset files; {len(manifest)} icon/cursor packs; "
        "Plasma panel layout and appearance settings."
    )
    if dry:
        return

    if (
        subprocess.run(
            ["pgrep", "-u", str(os.getuid()), "-x", "plasmashell"],
            stdout=subprocess.DEVNULL,
        ).returncode
        == 0
    ):
        raise SystemExit(
            "Log out of Plasma and run install from a text console so Plasma "
            "cannot overwrite the restored layout."
        )

    activity = next(
        iter(re.findall(r"^activityId=(\S+)$", (CONFIG / LAYOUT).read_text(), re.M)),
        None,
    ) if (CONFIG / LAYOUT).exists() else None
    if not activity:
        raise SystemExit(
            "Log into Plasma once, then log out, to initialize the destination activity."
        )

    backup_dir = Path(
        tempfile.mkdtemp(
            prefix=f"plasma-restore-{datetime.now():%Y%m%d}-", dir=HOME
        )
    )
    print("Backup:", backup_dir, flush=True)

    def backup(path, root, group):
        if path.exists() or path.is_symlink():
            target = backup_dir / group / path.relative_to(root)
            target.parent.mkdir(parents=True, exist_ok=True)
            if path.is_dir() and not path.is_symlink():
                shutil.copytree(path, target, symlinks=True)
            else:
                shutil.copy2(path, target, follow_symlinks=False)

    cli_targets = {CONFIG / LAYOUT, cli} | {
        CONFIG / file for file, _, _, _ in prefs
    }
    for path in cli_targets:
        backup(path, CONFIG, "config")

    for src, dst in sources:
        root, group = ((CONFIG, "config") if (FILES / "config") in src.parents
                       else (DATA, "data"))
        backup(dst, root, group)
        dst.parent.mkdir(parents=True, exist_ok=True)
        if dst.is_symlink() or dst.is_file():
            dst.unlink()
        elif dst.is_dir():
            shutil.rmtree(dst)
        shutil.copy2(src, dst, follow_symlinks=False)

    for entry in manifest:
        dst = DATA / entry["dest"] / entry["name"]
        backup(dst, DATA, "data")
        (DATA / entry["dest"]).mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(dir=DATA) as td:
            with tarfile.open(PACKS / entry["archive"]) as tar:
                tar.extractall(td, filter="data")
            if dst.is_symlink():
                dst.unlink()
            elif dst.exists():
                shutil.rmtree(dst)
            shutil.move(str(Path(td) / entry["name"]), dst)

    cli.parent.mkdir(parents=True, exist_ok=True)
    cli.write_text(json.dumps(cfg, indent=2) + "\n")
    (CONFIG / LAYOUT).write_text(text.replace("@@ACTIVITY@@", activity))

    for file, groups, key, value in prefs:
        args = ["kwriteconfig6", "--file", str(CONFIG / file)]
        for group in groups:
            args += ["--group", group]
        args += ["--key", key, "--", value]
        subprocess.run(args, check=True)

    if shutil.which("kbuildsycoca6"):
        subprocess.run(
            ["kbuildsycoca6", "--noincremental"],
            check=False,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    if shutil.which("gtk-update-icon-cache"):
        for entry in manifest:
            directory = DATA / entry["dest"] / entry["name"]
            if directory.is_dir():
                subprocess.run(
                    ["gtk-update-icon-cache", "-q", "-t", "-f", str(directory)],
                    check=False,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                )
    missing = missing_widgets()
    if missing:
        print("Missing widgets (install them before logging back in):")
        for plugin in missing:
            print(" -", plugin)
        print("Run ./desktop.py deps to install the known packages.")
    print("Restore complete. Log in to Plasma.")


PLASMA_PACKAGES = ["plasma-desktop", "konsole", "kvantum"]
AUR_PACKAGES = ["plasma6-applets-appgrid"]


def deps():
    """Install the desktop packages and the non-packaged AppGrid widget."""
    if shutil.which("pacman"):
        subprocess.run(["pacman", "-S", "--needed", *PLASMA_PACKAGES], check=False)
    else:
        print("pacman not found; install manually:", " ".join(PLASMA_PACKAGES))
    helper = next((h for h in ("yay", "paru") if shutil.which(h)), None)
    if helper:
        subprocess.run([helper, "-S", "--needed", *AUR_PACKAGES], check=False)
    else:
        print(
            "No AUR helper found; install the AppGrid widget with your helper:",
            " ".join(AUR_PACKAGES),
        )


def plugin_roots():
    roots = [DATA / "plasma/plasmoids", Path("/usr/share/plasma/plasmoids")]
    roots += [Path(p) / "plasma/applets" for p in (
        "/usr/lib/qt6/plugins", "/usr/lib64/qt6/plugins", "/usr/lib/qt/plugins"
    )]
    return [r for r in roots if r.is_dir()]


def missing_widgets():
    if not (REPO / "files" / LAYOUT).exists():
        return []
    ids = set(re.findall(r"^plugin=(\S+)$", (REPO / "files" / LAYOUT).read_text(), re.M))
    ids -= {"org.kde.panel", "org.kde.plasma.folder"}
    missing = []
    roots = plugin_roots()
    for plugin in sorted(ids):
        found = any(
            (root / plugin).exists()
            or (root / f"{plugin}.so").exists()
            or list(root.glob(f"**/{plugin}.so"))
            for root in roots
        )
        if not found:
            missing.append(plugin)
    return missing


def main():
    parser = argparse.ArgumentParser(
        description="Capture or restore this Plasma desktop's themes and widgets."
    )
    parser.add_argument("action", choices=["capture", "install", "deps"])
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    if args.action == "capture":
        capture()
    elif args.action == "deps":
        deps()
    else:
        install(args.dry_run)


if __name__ == "__main__":
    main()
