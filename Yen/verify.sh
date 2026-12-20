#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
HOME=$(mktemp -d)
export HOME
trap 'rm -rf "$HOME"' EXIT
root="$HOME/Library/Input Methods"
app="$root/WenInk.app"
phrases="$HOME/Library/Application Support/WenInk/UserPhrases.txt"
mkdir -p "$root/McBopomofo.app"
echo untouched > "$root/McBopomofo.app/control"
legacy="$HOME/Library/Application Support/YenType/UserPhrases.txt"
mkdir -p "$(dirname "$legacy")"
echo '言 ㄧㄢˊ' > "$legacy"
installer="${BUILD_DIR:-$PWD/.yen-build}/install.command"
"$installer"
cmp "$legacy" "$phrases"
echo '燕字 ㄧㄢˋ-ㄗˋ' > "$phrases"
cp "$phrases" "$HOME/expected"
"$installer"
cmp "$HOME/expected" "$phrases"
[[ "$(cat "$root/McBopomofo.app/control")" == untouched ]]
codesign --verify --strict "$app"
"$app/Contents/MacOS/WenInk" --smoke-test
echo "PASS • isolated install and upgrade preserved dictionary and sibling app"
