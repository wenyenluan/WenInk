#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
build=$(mktemp -d)
export build
trap 'rm -rf "$build"' EXIT
bash Yen/native.sh
xcrun clang++ -std=c++20 -fobjc-arc -O2 -Wno-deprecated-declarations -ISource/Engine -IYen/OpenCC/src -c Yen/Engine.mm -o "$build/Engine.o"
cp iOS/Resources/wenink_context.idx iOS/Resources/wenink_*.txt Yen/OpenCC/*.ocd2 iOS/Resources/{data.txt,Readings.idx} "$build/"
xcrun swiftc -swift-version 5 -import-objc-header Yen/Engine.h Yen/{Session,Tests}.swift iOS/Keyboard/TouchInput.swift iOS/Tests/main.swift "$build/Engine.o" "$build"/obj/*.o -lc++ -framework AppKit -o "$build/check"
"$build/check" "$build"
