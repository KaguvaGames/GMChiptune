#!/bin/bash
# Builds tests/bench.cpp like tests/run.sh builds the engine test (-O2, libgme built the same way) and runs it.
#     bash tests/bench.sh [output folder for the WAV files]
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
S="$ROOT/source/GMChiptune_gml/extensions/GMChiptune/source"
OUT="${TMPDIR:-/tmp}/gmchiptune_bench"; WAVS="${1:-$OUT/wav}"; mkdir -p "$WAVS"
FLAGS="-O2 -ffp-contract=off"
cmake -S "$S/third_party/libgme" -B "$OUT/gme" -G Ninja -DCMAKE_BUILD_TYPE=Release -DGME_BUILD_SHARED=OFF -DGME_BUILD_STATIC=ON \
  -DGME_ZLIB=OFF -DGME_YM2612_EMU=Nuked -DGME_BUILD_EXAMPLES=OFF -DGME_BUILD_TESTING=OFF -DCMAKE_CXX_FLAGS="$FLAGS -w" >/dev/null
cmake --build "$OUT/gme" >/dev/null
c++ -std=c++17 $FLAGS -I"$S/src/core" -I"$S/third_party/libgme" "$ROOT/tests/bench.cpp" "$S"/src/core/*.cpp "$OUT/gme/gme/libgme.a" -o "$OUT/bench"
"$OUT/bench" "$ROOT/source/GMChiptune_gml/datafiles/chiptune_test" "$WAVS"
