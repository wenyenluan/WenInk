#!/bin/bash
set -eu
e=Source/Engine
o=Yen/OpenCC
mkdir -p "$build/obj"
export e o
compile_native() {
  local obj="$build/obj/${1##*/}.o"
  if [[ ! -f "$obj" || "$1" -nt "$obj" || "$build/headers" -nt "$obj" ]]; then
    xcrun clang++ -std=c++20 -O2 -Wno-deprecated-declarations -DNDEBUG -I"$e" -I"$o/src" -I"$o/marisa/include" -I"$o/marisa/lib" -c "$1" -o "$obj" || exit 1
  fi
}
export -f compile_native
if [[ ! -f "$build/headers" ]] || [[ -n "$(find "$e" Yen \( -name '*.h' -o -name '*.hpp' -o -name 'native.sh' \) -newer "$build/headers" -print -quit)" ]]; then
  touch "$build/headers"
fi
{ printf '%s\n' "$e"/{AssociatedPhrasesV2,ByteBlockBackedDictionary,McBopomofoLM,MemoryMappedFile,ParselessLM,ParselessPhraseDB,PhraseReplacementMap,UTF8Helper,UserPhrasesLM,Mandarin/Mandarin,gramambular2/reading_grid}.cpp "$o"/src/*.cpp
  find "$o/marisa/lib" -name '*.cc'
} | xargs -P 6 -n 1 /bin/bash -c 'compile_native "$1"' _
