#!/bin/bash
# Builds and runs tests/core_test.cpp: GMChiptune's engine (src/core) with libgme, without GameMaker. Linux or macOS.
#     bash tests/run.sh [fast|safe]      safe = with the address and undefined behaviour sanitizers
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
S="$ROOT/source/GMChiptune_gml/extensions/GMChiptune/source"
MODE="${1:-fast}"
OUT="${TMPDIR:-/tmp}/gmchiptune_core_$MODE"
FLAGS="-O2 -ffp-contract=off"
[ "$MODE" = safe ] && FLAGS="-O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -ffp-contract=off"
# libgme's Z80 cores index 8 bytes before a register array and land inside the same struct: legal memory, so only that check is off.
GMEFLAGS="$FLAGS"
[ "$MODE" = safe ] && GMEFLAGS="$FLAGS -fno-sanitize=bounds"
cmake -S "$S/third_party/libgme" -B "$OUT/gme" -G Ninja -DCMAKE_BUILD_TYPE=Release -DGME_BUILD_SHARED=OFF -DGME_BUILD_STATIC=ON \
  -DGME_ZLIB=OFF -DGME_YM2612_EMU=Nuked -DGME_BUILD_EXAMPLES=OFF -DGME_BUILD_TESTING=OFF -DCMAKE_CXX_FLAGS="$GMEFLAGS -w" >/dev/null
cmake --build "$OUT/gme" >/dev/null
c++ -std=c++17 $FLAGS -Wall -Wextra -I"$S/src/core" -I"$S/third_party/libgme" \
  "$ROOT/tests/core_test.cpp" "$S"/src/core/*.cpp "$OUT/gme/gme/libgme.a" -o "$OUT/core_test"
"$OUT/core_test" "$ROOT/source/GMChiptune_gml/datafiles/chiptune_test"
