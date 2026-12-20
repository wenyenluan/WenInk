#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
root="$HOME/Library/Input Methods"
support="$HOME/Library/Application Support/WenInk"
target="$root/WenInk.app"
id=local.yen.inputmethod.WenInk
check_id() {
  [[ ! -L "$1" && "$(plutil -extract CFBundleIdentifier raw "$1/Contents/Info.plist")" == "$id" ]] ||
    { echo "Unexpected app at $1. Stopping."; exit 1; }
}
mkdir -p "$root" "$support"
stage=$(mktemp -d "$root/.WenInk.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
if [[ -d WenInk.app ]]; then
  ditto --norsrc WenInk.app "$stage/WenInk.app"
else
  ditto -x -k WenInk.zip "$stage"
fi
new="$stage/WenInk.app"
check_id "$new"
codesign --verify --strict "$new"
if [[ -e "$target" || -L "$target" ]]; then
  check_id "$target"
  backup=$(mktemp -d "$support/backup.XXXXXXXX")
  mv "$target" "$backup/WenInk.app"
  echo "Previous version saved in $backup"
fi
if ! mv "$new" "$target"; then
  if [[ -n "${backup:-}" ]]; then mv "$backup/WenInk.app" "$target"; fi
  exit 1
fi
legacy="$HOME/Library/Application Support/YenType/UserPhrases.txt"
if [[ -f "$legacy" && ! -L "$legacy" && ! -e "$support/UserPhrases.txt" && ! -L "$support/UserPhrases.txt" ]]; then
  cp -n "$legacy" "$support/UserPhrases.txt"
fi
echo "Installed $target. Log out and back in, then add WenInk under Keyboard → Input Sources."
