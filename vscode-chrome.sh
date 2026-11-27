#!/usr/bin/env bash
# Prepare a writable VS Code install for the Custom UI Style extension.
set -euo pipefail
src=/usr/share/code
dst=${XDG_DATA_HOME:-$HOME/.local/share}/plasma-vscode
stamp=$(jq -r '.commit' "$src/resources/app/product.json")
[[ -n $stamp && $stamp != null ]]
mkdir -p "$(dirname "$dst")"
exec 9>"$dst.lock"
flock 9
if [[ ! -f $dst/.package-commit || $(<"$dst/.package-commit") != "$stamp" ]]; then
  [[ ! -e $dst || -f $dst/.package-commit ]]
  tmp=$(mktemp -d "${dst}.XXXXXX")
  trap 'rm -rf -- "$tmp"' EXIT
  tar -C "$src" --exclude='./resources/app/node-compile-cache' -cf - . | tar -C "$tmp" -xf -
  printf '%s\n' "$stamp" > "$tmp/.package-commit"
  rm -rf -- "$dst"
  mv "$tmp" "$dst"
fi
exec 9>&-
exec "$dst/bin/code" "$@"
