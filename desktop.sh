#!/usr/bin/env bash
# Capture and restore this Plasma 6 desktop's themes, widgets and settings.
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
home=$HOME
cfg=${XDG_CONFIG_HOME:-$home/.config}
data=${XDG_DATA_HOME:-$home/.local/share}
files=$repo/files
packs=$repo/packs
manifest=$packs/manifest.tsv
layout=plasma-org.kde.plasma.desktop-appletsrc

data_dirs=(
  plasma/desktoptheme
  plasma/plasmoids
  plasma/look-and-feel
  plasma/layout-templates
  plasma/wallpapers
  aurorae/themes
  color-schemes
  konsole
  wallpapers
  ksplash
  fonts
  sounds
)
config_dirs=(Kvantum gtk-3.0 gtk-4.0 btop)

die() { printf '%s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Usage: ./desktop.sh <action> [--dry-run]

Actions:
  capture        Snapshot themes, icons, widgets and settings into this repo
  install        Restore the snapshot (run from a TTY with Plasma stopped)
  deps           Install required packages and the AppGrid widget
  vscode-setup   Install VS Code styling without restoring Plasma
  vscode [args]  Launch the writable VS Code copy (forwards editor arguments)

Options:
  --dry-run      With install: show what would be replaced, change nothing
EOF
}

ini_dump() {
  # Print group<TAB>key<TAB>value for a KDE ini file.
  awk '
    BEGIN { group = "" }
    /^\[/ {
      group = $0
      sub(/^\[/, "", group)
      sub(/\]$/, "", group)
      next
    }
    /^[#;]/ || group == "" { next }
    {
      i = index($0, "=")
      if (i == 0) next
      printf "%s\t%s\t%s\n", group, substr($0, 1, i - 1), substr($0, i + 1)
    }
  ' "$1"
}

zen_profile() {
  # Resolve the default Zen profile from profiles.ini (relative path).
  local ini=${1:-$cfg/zen/profiles.ini} section="" key value path="" install=""
  [[ -f $ini ]] || return 1
  while IFS='=' read -r key value; do
    case $key in
      \[*) section=$key; continue ;;
    esac
    case $section in
      "[Install"*) [[ $key == Default ]] && install=$value ;;
      "[Profile"*) [[ $key == Path && -z $path ]] && path=$value ;;
    esac
  done < "$ini"
  [[ -n $install || -n $path ]] || return 1
  printf '%s\n' "${install:-$path}"
}

capture_settings() {
  local out=$1
  : > "$out"

  if [[ -f $cfg/kdeglobals ]]; then
    ini_dump "$cfg/kdeglobals" | awk -F'\t' -v OFS='\t' -v file=kdeglobals '
      $1 ~ /^Colors:/ || $1 ~ /^ColorEffects:/ || $1 == "Icons" ||
      $1 == "WM" || $1 == "KDE" { print file, $1, $2, $3; next }
      $1 == "General" && ($2 == "ColorScheme" || $2 == "font" ||
        $2 == "fixed" || $2 == "menuFont" || $2 == "smallestReadableFont" ||
        $2 == "toolBarFont") { print file, $1, $2, $3 }
    ' >> "$out"
  fi
  if [[ -f $cfg/kwinrc ]]; then
    ini_dump "$cfg/kwinrc" | awk -F'\t' -v OFS='\t' -v file=kwinrc '
      $1 == "org.kde.kdecoration2" { print file, $1, $2, $3 }
    ' >> "$out"
  fi
  if [[ -f $cfg/plasmarc ]]; then
    ini_dump "$cfg/plasmarc" | awk -F'\t' -v OFS='\t' -v file=plasmarc '
      $1 == "Theme" { print file, $1, $2, $3 }
    ' >> "$out"
  fi
  if [[ -f $cfg/kcminputrc ]]; then
    ini_dump "$cfg/kcminputrc" | awk -F'\t' -v OFS='\t' -v file=kcminputrc '
      $1 == "Mouse" && ($2 == "cursorTheme" || $2 == "cursorSize") {
        print file, $1, $2, $3
      }
    ' >> "$out"
  fi
  if [[ -f $cfg/konsolerc ]]; then
    ini_dump "$cfg/konsolerc" | awk -F'\t' -v OFS='\t' -v file=konsolerc '
      $1 == "Desktop Entry" && $2 == "DefaultProfile" { print file, $1, $2, $3 }
    ' >> "$out"
  fi
  if [[ -f $cfg/plasmashellrc ]]; then
    ini_dump "$cfg/plasmashellrc" | awk -F'\t' -v OFS='\t' -v file=plasmashellrc '
      $1 ~ /^PlasmaViews\]\[Panel [0-9]+(\]\[Defaults)?$/ {
        print file, $1, $2, $3
      }
    ' >> "$out"
  fi
}

fix_symlinks() {
  local pack_root=$1 name=$2 link target rest rel
  while IFS= read -r -d '' link; do
    target=$(readlink "$link")
    [[ $target == /* ]] || continue
    if [[ $target == */"$name"/* ]]; then
      rest=${target#*/"$name"/}
      rel=$(realpath -m --relative-to="$(dirname "$link")" "$pack_root/$rest")
      ln -sfn "$rel" "$link"
    else
      printf '  warning: unresolved symlink %s -> %s\n' "$link" "$target" >&2
      rm -f "$link"
    fi
  done < <(find "$pack_root" -type l -print0)
}

write_pack() {
  local name=$1 src=$2 stage=$3 pack_root archive
  pack_root=$stage/pack/$name
  cp -a "$src" "$pack_root"
  find "$pack_root" \( -name '*.original' -o -name 'icon-theme.cache' \
    -o -name '*.lock.*' -o -name '.git' -o -name '__pycache__' \) -prune \
    -exec rm -rf {} +
  fix_symlinks "$pack_root" "$name"
  archive=$name.tar.xz
  tar -C "$stage/pack" --owner=0 --group=0 --numeric-owner -cJf "$stage/packs/$archive" "$name"
  printf '%s\t%s\t%s\n' "$name" "$archive" "icons" >> "$stage/packs/manifest.tsv"
}

capture() {
  [[ -f $cfg/$layout ]] || die "Missing $cfg/$layout"

  local stage
  stage=$(mktemp -d "$repo/.capture.XXXXXX")
  trap 'rm -rf "$stage"' EXIT
  mkdir -p "$stage/files/config" "$stage/files/data" "$stage/packs" "$stage/pack"
  : > "$stage/packs/manifest.tsv"

  local rel src name
  for rel in "${data_dirs[@]}"; do
    [[ -d $data/$rel ]] || continue
    mkdir -p "$stage/files/data/$(dirname "$rel")"
    cp -a "$data/$rel" "$stage/files/data/$rel"
  done
  for rel in "${config_dirs[@]}"; do
    [[ -d $cfg/$rel ]] || continue
    mkdir -p "$stage/files/config/$(dirname "$rel")"
    cp -a "$cfg/$rel" "$stage/files/config/$rel"
  done

  if [[ -d $data/icons ]]; then
    mkdir -p "$stage/files/data/icons"
    shopt -s nullglob
    for src in "$data/icons"/*; do
      [[ -f $src || -L $src ]] || continue
      cp -a "$src" "$stage/files/data/icons/"
    done
    shopt -u nullglob
  fi

  if [[ -d $cfg/opencode/themes ]]; then
    mkdir -p "$stage/files/config/opencode/themes"
    cp -a "$cfg/opencode/themes/." "$stage/files/config/opencode/themes/"
  fi
  if [[ -f $cfg/opencode/cli.json ]]; then
    if command -v jq >/dev/null; then
      jq '.theme // {}' "$cfg/opencode/cli.json" > "$stage/files/cli-theme.json"
    else
      printf '{}\n' > "$stage/files/cli-theme.json"
      printf 'warning: jq not found; OpenCode theme not captured\n' >&2
    fi
  fi

  # Vencord themes are plain CSS; plugin settings stay out of the snapshot.
  if [[ -d $cfg/Vencord/themes ]]; then
    mkdir -p "$stage/files/config/Vencord/themes"
    cp -a "$cfg/Vencord/themes/." "$stage/files/config/Vencord/themes/"
  fi
  if [[ -f $cfg/Vencord/settings/settings.json ]]; then
    if command -v jq >/dev/null; then
      jq '{enabledThemes, nativeTitleBar, frameless, transparent,
        windowsMaterial, disableMinSize}' \
        "$cfg/Vencord/settings/settings.json" > "$stage/files/vencord.json"
    else
      printf 'warning: jq not found; Vencord theme settings not captured\n' >&2
    fi
  fi

  capture_settings "$stage/files/settings.tsv"

  local zen
  if zen=$(zen_profile); then
    if [[ -f $cfg/zen/$zen/user.js ]]; then
      mkdir -p "$stage/files/zen"
      cp "$cfg/zen/$zen/user.js" "$stage/files/zen/user.js"
    fi
    if [[ -d $cfg/zen/$zen/chrome ]]; then
      mkdir -p "$stage/files/zen/chrome"
      for src in "$cfg/zen/$zen/chrome/"*.css; do
        [[ -f $src ]] || continue
        cp "$src" "$stage/files/zen/chrome/"
      done
    fi
  fi

  local text
  text=$(<"$cfg/$layout")
  text=${text//"file://$data"/@@DATA_URI@@}
  text=${text//"$data"/@@DATA@@}
  printf '%s\n' "$text" | sed -E '
    /^(knownApps|recentApps|launchCounts|screenMapping|itemsOnDisabledScreens|ItemGeometries[^=]*)=/d
    s/^activityId=.*/activityId=@@ACTIVITY@@/
  ' > "$stage/files/$layout"

  find "$stage/files" \( -name '*.original' -o -name 'icon-theme.cache' \
    -o -name '*.lock.*' -o -name '.git' -o -name '__pycache__' \) -prune \
    -exec rm -rf {} +

  # GTK file bookmarks are personal data, not part of the theme snapshot.
  rm -f "$stage/files/config/gtk-3.0/bookmarks" \
        "$stage/files/config/gtk-3.0/gtk-bookmarks" \
        "$stage/files/config/gtk-4.0/bookmarks"

  declare -A seen=()
  for rel in "$data/icons" "$home/.icons"; do
    [[ -d $rel ]] || continue
    for src in "$rel"/*/; do
      [[ -d $src ]] || continue
      name=$(basename "${src%/}")
      [[ -n ${seen[$name]:-} ]] && continue
      seen[$name]=1
      write_pack "$name" "${src%/}" "$stage"
    done
  done

  local count packcount
  count=$(find "$stage/files" \( -type f -o -type l \) | wc -l)
  packcount=$(wc -l < "$stage/packs/manifest.tsv")

  rm -rf "$files" "$packs"
  mv "$stage/files" "$files"
  mv "$stage/packs" "$packs"
  trap - EXIT
  rm -rf "$stage"

  printf 'Captured %s asset files and %s icon/cursor packs.\n' "$count" "$packcount"
}

backup_path() {
  local path=$1 root=$2 group=$3 rel
  [[ -e $path || -L $path ]] || return 0
  rel=${path#"$root"/}
  mkdir -p "$backup/$group/$(dirname "$rel")"
  cp -a "$path" "$backup/$group/$rel"
}

copy_sources() {
  local src_root=$1 dst_root=$2 group=$3 src rel dst
  while IFS= read -r -d '' src; do
    rel=${src#"$src_root"/}
    dst=$dst_root/$rel
    backup_path "$dst" "$dst_root" "$group"
    mkdir -p "$(dirname "$dst")"
    rm -rf "$dst"
    if [[ -L $src ]]; then
      ln -s "$(readlink "$src")" "$dst"
    else
      cp -a "$src" "$dst"
    fi
  done < <(find "$src_root" \( -type f -o -type l \) -print0)
}

restore_cli() {
  local cli=$cfg/opencode/cli.json saved=$files/cli-theme.json
  [[ -f $saved ]] || return 0
  mkdir -p "$cfg/opencode"
  if command -v jq >/dev/null; then
    if [[ -f $cli ]]; then
      jq --slurpfile t "$saved" '.theme = $t[0]' "$cli" > "$cli.tmp"
      mv "$cli.tmp" "$cli"
    else
      jq -n --slurpfile t "$saved" \
        '{"$schema":"https://opencode.ai/v2/cli.json", theme: $t[0]}' > "$cli"
    fi
  else
    printf '{\n  "$schema": "https://opencode.ai/v2/cli.json",\n  "theme": %s\n}\n' \
      "$(cat "$saved")" > "$cli"
  fi
}

restore_vencord() {
  local settings=$cfg/Vencord/settings/settings.json saved=$files/vencord.json
  [[ -f $saved ]] || return 0
  if ! command -v jq >/dev/null; then
    printf 'note: jq not found; enable the Vencord theme and window options manually.\n'
    return 0
  fi
  mkdir -p "$(dirname "$settings")"
  if [[ -f $settings ]]; then
    backup_path "$settings" "$cfg" config
    jq --slurpfile v "$saved" '. * $v[0]' "$settings" > "$settings.tmp"
    mv "$settings.tmp" "$settings"
  else
    jq '.' "$saved" > "$settings"
  fi
}

missing_widgets() {
  [[ -f $files/$layout ]] || return 0
  local plugins plugin root missing=()
  plugins=$(sed -n 's/^plugin=//p' "$files/$layout" | sort -u |
    grep -vE '^(org\.kde\.panel|org\.kde\.plasma\.folder)$' || true)
  for plugin in $plugins; do
    for root in "$data/plasma/plasmoids" /usr/share/plasma/plasmoids \
      /usr/lib/qt6/plugins/plasma/applets /usr/lib64/qt6/plugins/plasma/applets; do
      if [[ -e $root/$plugin || -e $root/$plugin.so ]]; then
        continue 2
      fi
    done
    missing+=("$plugin")
  done
  if ((${#missing[@]})); then
    printf 'Missing widgets (install them before logging back in):\n'
    printf ' - %s\n' "${missing[@]}"
    printf 'Run ./desktop.sh deps to install the known packages.\n'
  fi
}

install_all() {
  local dry=$1
  command -v kwriteconfig6 >/dev/null || die "Install KDE Plasma 6 first."

  local count packcount
  count=$(find "$files" \( -type f -o -type l \) | wc -l)
  packcount=0
  [[ -f $manifest ]] && packcount=$(grep -c . "$manifest" || true)
  printf '%s asset files; %s icon/cursor packs; panel layout and appearance settings.\n' \
    "$count" "$packcount"
  [[ $dry == 1 ]] && return 0

  if pgrep -u "$(id -u)" -x plasmashell >/dev/null; then
    die "Log out of Plasma and run install from a text console so Plasma cannot overwrite the restored layout."
  fi

  local activity
  activity=$(sed -n 's/^activityId=//p' "$cfg/$layout" 2>/dev/null |
    head -n1 || true)
  [[ -n $activity ]] || die "Log into Plasma once, then log out, to initialize the destination activity."

  backup=$(mktemp -d "$home/plasma-restore-$(date +%Y%m%d)-XXXXXX")
  printf 'Backup: %s\n' "$backup"

  backup_path "$cfg/$layout" "$cfg" config
  backup_path "$cfg/opencode/cli.json" "$cfg" config
  copy_sources "$files/config" "$cfg" config
  copy_sources "$files/data" "$data" data

  local name archive dest target
  if [[ -f $manifest ]]; then
    while IFS=$'\t' read -r name archive dest; do
      [[ -n $name ]] || continue
      target=$data/$dest/$name
      backup_path "$target" "$data" data
      mkdir -p "$data/$dest"
      rm -rf "$target"
      tar -xJf "$packs/$archive" -C "$data/$dest"
    done < "$manifest"
  fi

  local text
  text=$(<"$files/$layout")
  text=${text//@@DATA_URI@@/"file://$data"}
  text=${text//@@DATA@@/"$data"}
  text=${text//@@ACTIVITY@@/"$activity"}
  printf '%s\n' "$text" > "$cfg/$layout"

  restore_cli
  restore_vencord

  local zen
  if zen=$(zen_profile); then
    if [[ -f $files/zen/user.js ]]; then
      backup_path "$cfg/zen/$zen/user.js" "$cfg" config
      cp "$files/zen/user.js" "$cfg/zen/$zen/user.js"
    fi
    if [[ -d $files/zen/chrome ]]; then
      for src in "$files/zen/chrome/"*.css; do
        [[ -f $src ]] || continue
        mkdir -p "$cfg/zen/$zen/chrome"
        backup_path "$cfg/zen/$zen/chrome/$(basename "$src")" "$cfg" config
        cp "$src" "$cfg/zen/$zen/chrome/"
      done
    fi
  elif [[ -d $files/zen ]]; then
    printf 'note: Zen profile not found; start Zen once, then re-run install for its theme.\n'
  fi

  if [[ -f $files/settings.tsv ]]; then
    local file group key value part
    local -a group_args parts
    while IFS=$'\t' read -r file group key value; do
      [[ -n $file ]] || continue
      group_args=()
      mapfile -t parts < <(printf '%s\n' "$group" | sed 's/\]\[/\n/g')
      for part in "${parts[@]}"; do
        group_args+=(--group "$part")
      done
      kwriteconfig6 --file "$cfg/$file" "${group_args[@]}" --key "$key" -- "$value"
    done < "$files/settings.tsv"
  fi

  if command -v kbuildsycoca6 >/dev/null; then
    kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
  fi
  if command -v gtk-update-icon-cache >/dev/null && [[ -f $manifest ]]; then
    while IFS=$'\t' read -r name archive dest; do
      [[ -d $data/$dest/$name ]] &&
        gtk-update-icon-cache -q -t -f "$data/$dest/$name" >/dev/null 2>&1 || true
    done < "$manifest"
  fi

  if [[ -x /usr/share/code/bin/code ]]; then setup_vscode; fi
  missing_widgets
  printf 'Restore complete. Log in to Plasma.\n'
}

deps() {
  if command -v pacman >/dev/null; then
    if ! sudo pacman -S --needed plasma-desktop konsole kvantum; then
      printf 'warning: pacman did not complete\n' >&2
    fi
  else
    printf 'pacman not found; install manually: plasma-desktop konsole kvantum\n'
  fi

  local helper=""
  if command -v yay >/dev/null; then
    helper=yay
  elif command -v paru >/dev/null; then
    helper=paru
  fi
  if [[ -n $helper ]]; then
    "$helper" -S --needed plasma6-applets-appgrid || true
  else
    printf 'No AUR helper found; install the AppGrid widget with your helper: plasma6-applets-appgrid\n'
  fi
}

prepare_vscode() (
  set -e
  local src=/usr/share/code dst=$data/plasma-vscode stamp tmp
  [[ -x $src/bin/code ]] || die "Install VS Code under $src first."
  stamp=$(jq -er '.commit | strings | select(length > 0)' "$src/resources/app/product.json")
  mkdir -p "$data"
  exec 9>"$dst.lock"
  flock 9
  if [[ ! -f $dst/.package-commit || $(<"$dst/.package-commit") != "$stamp" ]]; then
    [[ ! -e $dst || -f $dst/.package-commit ]] || die "Unmanaged directory: $dst"
    tmp=$(mktemp -d "${dst}.XXXXXX")
    trap 'rm -rf -- "$tmp"' EXIT
    tar -C "$src" --exclude='./resources/app/node-compile-cache' -cf - . | tar -C "$tmp" -xf -
    printf '%s\n' "$stamp" > "$tmp/.package-commit"
    rm -rf -- "$dst"
    mv "$tmp" "$dst"
  fi
  # Code 1.147 ignores an explicit native menu on Linux with custom chrome.
  # Also update the style loader's baselines so Reload preserves this choice.
  if [[ ! -e $dst/.plasma-appmenu ]]; then
    local out=$dst/resources/app/out file
    for file in "$out"/mainImpl{,.custom-ui-style}.js \
      "$out"/vs/workbench/workbench.desktop.main{,.custom-ui-style}.js; do
      [[ -f $file ]] || continue
      sed -Ei 's/menuStyle==="native"\?!\(![[:alnum:]_$]+&&!e\)/menuStyle==="native"?true/' "$file"
    done
    touch "$dst/.plasma-appmenu"
  fi
)

setup_vscode() {
  local settings=$cfg/Code/User/settings.json bin=$home/.local/bin/plasma-vscode
  local tmp src input=/dev/null
  prepare_vscode
  mkdir -p "$(dirname "$settings")" "$data/applications"
  install -Dm755 "$repo/desktop.sh" "$bin"
  install -m644 "$repo/vscode-chrome.css" "$cfg/Code/plasma-chrome.css"
  if [[ ! -e $settings ]] || jq -e 'type == "object"' "$settings" >/dev/null 2>&1; then
    tmp=$(mktemp "${settings}.XXXXXX")
    [[ ! -f $settings ]] || input=$settings
    jq -n --slurpfile existing "$input" --slurpfile palette "$repo/vscode-colors.json" \
      '($existing[0] // {}) | .["window.titleBarStyle"]="custom" |
       .["window.controlsStyle"]="custom" | .["window.customTitleBarVisibility"]="auto" |
       .["window.menuStyle"]="native" | .["window.menuBarVisibility"]="classic" |
       .["workbench.colorCustomizations"] += $palette[0] |
       .["window.commandCenter"]=false | .["workbench.layoutControl.enabled"]=false |
       .["custom-ui-style.electron"] += {transparent:true,backgroundColor:"#00000000"} |
       .["custom-ui-style.external.imports"] |= ((. // []) as $a |
       "file://${userHome}/.config/Code/plasma-chrome.css" as $url |
       if ($a | index($url)) == null then $a + [$url] else $a end)' > "$tmp"
    mv "$tmp" "$settings"
  else
    printf 'VS Code settings contain JSONC; merge the README settings manually.\n'
  fi
  for src in /usr/share/applications/com.microsoft.VSCode*.desktop; do
    [[ -f $src ]] || continue
    awk -v bin="$bin" '/^Exec=code( |$)/ {$0="Exec=\"" bin "\"" substr($0,10)} {print}' \
      "$src" > "$data/applications/${src##*/}"
  done
  "$data/plasma-vscode/bin/code" --install-extension subframe7536.custom-ui-style
  printf 'Quit VS Code, reopen from KDE, and run Custom UI Style: Reload.\n'
}

if [[ ${0##*/} == plasma-vscode || ${1:-} == vscode ]]; then
  [[ ${0##*/} == plasma-vscode ]] || shift
  prepare_vscode
  # Give Plasma's registrar an X11 window ID to associate with the menu.
  if [[ ${XDG_SESSION_TYPE:-} == wayland && -n ${DISPLAY:-} ]]; then
    exec "$data/plasma-vscode/bin/code" --ozone-platform=x11 "$@"
  fi
  exec "$data/plasma-vscode/bin/code" "$@"
fi

action=""
dry=0
for arg in "$@"; do
  case $arg in
    capture | install | deps | vscode-setup) action=$arg ;;
    --dry-run) dry=1 ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done

case $action in
  capture) capture ;;
  install) install_all "$dry" ;;
  deps) deps ;;
  vscode-setup) setup_vscode ;;
  *) usage >&2; exit 2 ;;
esac
