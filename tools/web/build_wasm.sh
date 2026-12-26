#!/bin/bash
# Compiles GMChiptune for HTML5 on the Mac (emsdk 4.0.15) and makes the two files here. From the laptop, Git Bash.
#     bash tools/web/build_wasm.sh            both modules
#     ONLY=libgme bash tools/web/build_wasm.sh    only libgme's module (GMChiptune_libgme.js)
#
# Two WebAssembly modules, each with its own memory (LGPL-2.1: libgme stays a separate, swappable part):
#   GMChiptune_libgme.js  libgme 0.6.6 (LGPL) + src/core/ct_gme_native.cpp (the ctb_* calls on gme.h). Exports ctb_*, malloc, free.
#   GMChiptune.js         GMChiptune's engine and GameMaker functions. Imports ctb_*: tools/web/bridge.js passes them over.
# To use another build of libgme: build libgme.wasm the way the first part below does (any libgme with the same gme.h), then
#     python tools/web/make_web.py --libgme libgme.wasm
set -e
cd "$(dirname "$0")/../.."
bash tools/mac/sync_to_mac.sh
ssh macmini "~/tools/heavy.sh env X='${X:-}' OPT='${OPT:-}' ONLY='${ONLY:-}' bash -s" <<'R'
set -e -o pipefail
source ~/tools/emsdk/emsdk_env.sh >/dev/null 2>&1
export PATH="$HOME/tools/bin:$PATH"   # cmake, ninja
S=~/Github/GMChiptune/source/GMChiptune_gml/extensions/GMChiptune/source; O=/tmp/gmchiptune_wasm; rm -rf $O; mkdir -p $O; cd $O
G=$S/third_party/libgme
# The same sound as the native builds: no fused multiply-add. No build paths inside
F="${OPT:--O2} -DNDEBUG -ffp-contract=off -fvisibility=hidden -ffunction-sections -fdata-sections -ffile-prefix-map=$S=. $X"
LINK="-sSTANDALONE_WASM --no-entry -sALLOW_MEMORY_GROWTH=1 -sINITIAL_MEMORY=4MB -sSTACK_SIZE=512KB -sFILESYSTEM=0 -Wl,--gc-sections"

# 1. libgme's module: libgme's own CMake (Nuked YM2612, no zlib), static, then linked with the ctb_* calls
emcmake cmake -S $G -B gme -G Ninja -DCMAKE_BUILD_TYPE=Release -DGME_BUILD_SHARED=OFF -DGME_BUILD_STATIC=ON -DGME_ZLIB=OFF \
  -DGME_YM2612_EMU=Nuked -DGME_BUILD_TESTING=OFF -DGME_BUILD_EXAMPLES=OFF -DCMAKE_CXX_FLAGS="$F -fno-exceptions -w" > gme.log 2>&1 || { tail -5 gme.log; exit 1; }
cmake --build gme >> gme.log 2>&1 || { grep -iE "error|not found" gme.log | head; exit 1; }
CTB=$(grep -o 'ctb_[a-z0-9_]*(' $S/src/core/ct_gme.h | tr -d '(' | sort -u | sed 's/^/,_/' | tr -d '\n')
em++ -std=c++17 $F -fno-exceptions -Wall -Wextra -DCT_LIBGME_MODULE -I$G -c $S/src/core/ct_gme_native.cpp -o ctb.o
em++ $F -fno-exceptions ctb.o gme/gme/libgme.a -o libgme.wasm $LINK -sEXPORTED_FUNCTIONS=_malloc,_free$CTB -sERROR_ON_UNDEFINED_SYMBOLS=0
ls -la libgme.wasm
[ "$ONLY" = libgme ] && exit 0

# 2. GMChiptune's module: everything but libgme. The ctb_* calls stay imports (env.ctb_*). Our code catches C++ exceptions
#    at the GameMaker functions: WebAssembly's own exceptions (Chrome 95, Firefox 100, Safari 15.2 and newer) cost no speed
F="$F -fwasm-exceptions"
INC="-I$S -I$S/src -I$S/src/native -I$S/src/core -I$S/code_gen -isystem $G"
printf '%s\n' $S/src/core/*.cpp $S/src/native/*.cpp $S/code_gen/native/*.cpp $S/code_gen/core/*.cpp \
  | xargs -P 4 -I{} sh -c 'em++ -std=c++17 $0 -Wall -Wextra $1 -c $2 -o $(basename $2).o' "$F" "$INC" {}
EXPORTS=$(grep -o '__EXT_NATIVE__[A-Za-z0-9_]*' $S/code_gen/native/GMChiptuneInternal_exports.h | sort -u | sed 's/^/,_/' | tr -d '\n')
em++ $F $(ls *.o | grep -v '^ctb.o$') -o GMChiptune.wasm $LINK -sEXPORTED_FUNCTIONS=_malloc,_free$EXPORTS -sERROR_ON_UNDEFINED_SYMBOLS=0
ls -la GMChiptune.wasm
R
mkdir -p _work/web
scp -q macmini:/tmp/gmchiptune_wasm/libgme.wasm _work/web/
python tools/web/make_web.py --libgme _work/web/libgme.wasm
if [ "${ONLY:-}" != libgme ]; then
  scp -q macmini:/tmp/gmchiptune_wasm/GMChiptune.wasm _work/web/
  python tools/web/make_web.py _work/web/GMChiptune.wasm
fi
python tools/sync_yy.py
