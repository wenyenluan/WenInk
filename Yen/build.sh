#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
out="${BUILD_DIR:-$PWD/.yen-build}"
export MACOSX_DEPLOYMENT_TARGET=13.0
make -C Source/Data data.txt
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
export build="$stage"
mkdir -p "$out"
bash Yen/native.sh
xcrun clang++ -std=c++20 -fobjc-arc -O2 -Wno-deprecated-declarations -ISource/Engine -IYen/OpenCC/src -c Yen/Engine.mm -o "$build/Engine.o"
app="$stage/WenInk.app"
contents="$app/Contents"
res="$contents/Resources"
mkdir -p "$contents/MacOS" "$res/Notices" "$res/en.lproj" "$res/zh-Hant.lproj"
cp Yen/Info.plist "$contents/"
python3 Yen/filter.py "$res/data.txt"
python3 iOS/Resources/index.py "$res"
cp iOS/Resources/wenink_context.idx iOS/Resources/wenink_*.txt Yen/OpenCC/*.ocd2 Yen/Icons/WenInk*.tiff "$res/"
cp LICENSE.txt ACKNOWLEDGEMENTS.md Yen/Notices/* "$res/Notices/"
grep -h '^// Copyright' Source/Engine/{,gramambular2/,Mandarin/}*.{h,cpp} | sort -u > "$res/Notices/Engine.txt"
for lang in en zh-Hant; do
  echo '"local.yen.inputmethod.WenInk.Zhuyin" = "文言 WenInk 注音";' > "$res/$lang.lproj/InfoPlist.strings"
done
plutil -lint "$contents/Info.plist"
bin="$contents/MacOS/WenInk"
compile_app() {
  xcrun swiftc -swift-version 5 -Osize -whole-module-optimization -import-objc-header Yen/Engine.h Yen/{Controller,Session,main}.swift iOS/Keyboard/TouchInput.swift "$@" "$build/Engine.o" "$build"/obj/*.o -lc++ -Xlinker -dead_strip -o "$bin"
  xcrun strip -x "$bin"
  codesign -f -s - --identifier local.yen.inputmethod.WenInk "$app"
  codesign --verify --strict "$app"
}
compile_app -D TESTING Yen/Tests.swift
"$bin" --test
compile_app
ditto -c -k --norsrc --keepParent "$app" "$build/WenInk.zip"
mv "$build/WenInk.zip" "$out/WenInk.zip"
cp Yen/install.command "$out/"
echo "Built $out/WenInk.zip"
