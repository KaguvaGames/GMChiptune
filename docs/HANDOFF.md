# Notes for developers

## Where things are

E = `source/GMChiptune_gml/extensions/GMChiptune`, S = `E/source`.

| | |
|---|---|
| `S/spec.gmidl` | the functions. extgen makes `S/code_gen`, the script `GMChiptune_API` and most of `E/GMChiptune.yy` from it |
| `S/src/core/ct_music.*` | the engine: one `Music`, no GameMaker in it. `tests/core_test.cpp` tests it alone |
| `S/src/core/ct_gme.h`, `ct_gme_native.cpp` | the ONLY place that calls libgme: `ctb_*` functions with plain numbers and copied texts. On the web this file goes into libgme's own module |
| `S/src/core/ct_inflate.cpp` | unpacks .vgz (libgme is built without zlib) |
| `S/src/native/GMChiptune_native.cpp` | the functions of the spec: music numbers, checks of arguments, buffers |
| `S/third_party/libgme` | libgme 0.6.6, unchanged, made by `tools/vendor_libgme.py` from the official archive. Never edit it |
| `S/third_party/CMakeLists.txt` | builds libgme as its own shared library, exporting only `gme_*` |
| `tools/web` | WebAssembly: `build_wasm.sh` (on the Mac) makes two modules, `bridge.js` joins them, `make_web.py` writes `E/GMChiptune.js` and `E/GMChiptune_libgme.js` |
| `scripts/GMChiptune_Tools` | `chiptune_load`, `ChiptunePlayer` and the tools, in GML |
| `scripts/scr_ct_*`, `objects/obj_ct_app` | demo and self-test. `tools/gen_demo_yy.py` makes their .yy files |
| `tools/music/make_chips.py` | writes every test file byte by byte: one theme, with small players in 6502, HuC6280, Z80, Game Boy and SPC700 machine code, and as VGM and GYM logs |
| `tests/gme_probe.cpp` | checks the test files with libgme alone (titles, lengths, every voice audible) |

## How it works

- **libgme is a separate library everywhere** (LGPL, see the README): `libgme.dll`, `libgme.dylib` (`@rpath`,
  `@loader_path`), `libgme.so` (`$ORIGIN`), `lib/<abi>/libgme.so`, `libgme.framework` (iOS, dynamic, embedded:
  `iosThirdPartyFrameworkEntries` with `embed 1`, the way GameMaker's EOS extension does it), and on HTML5 its own
  WebAssembly module. Only `ct_gme_native.cpp` includes `gme.h`.
- **Two WebAssembly modules.** `GMChiptune_libgme.js` = libgme + `ct_gme_native.cpp` (built with `-DCT_LIBGME_MODULE`,
  no exceptions), exporting `ctb_*`, `malloc`, `free` and its memory. `GMChiptune.js` = the engine and extgen's glue,
  importing `env.ctb_*`. `bridge.js` forwards each call and copies the bytes that pointers point to from one memory to
  the other. `ready()` waits for both.
- **Two places in a track.** `render` works out the next sound; `sync` says how much was heard. Frames never go back,
  also after a seek, so the player can always say "this many frames were heard".
- **Position is counted in whole frames** from the last change of step (`base_`, `baseFrames_`): adding seconds frame
  by frame drifted by one frame over a minute.
- **Our own fade.** libgme's fade is off (`ctb_set_fade(-1, 0)`, autoload limit off); the engine fades in double and
  rounds with `floor(x + 0.5)`. With `-ffp-contract=off` this gives the same samples on every compiler.
- **Seek starts the track again** and runs forward: libgme's own seek is not sample-exact for every format, and then
  the same time gave different sound depending on where you came from.
- **The player** renders in the game's step, in pieces of 0.05 seconds or more, into buffers of an audio queue. It is
  the player of GMOpenMPT with a new engine under it.

## Build

| | |
|---|---|
| after a change of `spec.gmidl` | `bash tools/mac/extgen.sh` (extgen on the Mac, takes the result back, patches, `tools/sync_yy.py`) |
| Windows | `tools/windows/ct_build.ps1` (GMChiptune.dll and libgme.dll) |
| Linux | `tools/linux/ct_build.sh` (Ubuntu 22.04 for its older glibc; libstdc++ linked in) |
| macOS, with the self-test | `tools/mac/ct_run_mac.sh` |
| Android | `tools/windows/ct_android.ps1` (needs an NDK), then `tools/windows/ct_apk.ps1 -Autotest` |
| iOS | `tools/mac/ct_ios_libgme.sh` (libgme.zip), `AUTOTEST=1 tools/mac/ct_ios_build.sh`, then `tools/mac/ct_ios_sim.sh` |
| HTML5 | `tools/web/build_wasm.sh` (`ONLY=libgme` for libgme alone), then `tools/web/run_web.sh` |
| the yy entries of libgme | `python tools/sync_yy.py` adds them when the files exist |

Never run `gm-cli resourcetool` on the project. Igor builds a copy, never this folder.

## Test

- `bash tests/run.sh fast` and `safe` (address and undefined behaviour sanitizers; `-fsanitize=bounds` is off for
  libgme only: its Z80 cores index a register array from inside its struct on purpose). `CT_TRACE=1` prints each
  broken file as it is opened. The checksums must be the same on every platform.
- The demo tests itself with `GMCHIPTUNE_AUTOTEST=1`, `-autotest` or `?autotest=1`, writes
  `gmchiptune_autotest_log.txt` (last line `RESULT=PASS` or `FAIL`) and a picture of each page. It turns the master
  gain to 0 first: nothing is heard.
- `bash tests/bench.sh` measures how long a second of music takes per chip (the README's speed table) and writes 60 s WAV files.
- `tools/linux/run_linux.sh` compiles for Linux on the Windows PC and runs it in the Ubuntu machine's desktop.
- Checksums in `scr_ct_tests` (`ct_files`) are CRC-32 of the first 3 seconds at 44100 Hz. GameMaker's
  `buffer_crc32` gives the value before the last inversion: `ct_crc` inverts it.

## A newer libgme

Download the release archive from github.com/libgme/game-music-emu, note its SHA-256, run `tools/vendor_libgme.py`.
Check that the MAME YM2612 file stays out (GPL). Run the engine's tests: the checksums may change (other emulation);
take them from one platform and compare the others. Then rebuild every libgme (desktop, Android, iOS, web).

## Traps of libgme 0.6.6 that cost time

- `gme_mute_voices` must be set before `gme_start_track`. The YM2612 forgets its mutes on reset: the engine turns
  `ignore_silence` on around start and seek, then mutes again.
- An .nsfe without a DATA chunk (or with a broken DATA name) loads without an error and then runs an emulator that was
  never set up: a crash or a hang. `nsfeComplete()` in `ct_music.cpp` refuses such files first.
- libgme ignores the NSFe `fade` chunk (8 seconds), and plays the YM2413 silent.
- 6 seconds of silence end a track unless `IgnoreSilence` is on.
- CMake's VERSION on the shared library made macOS write `libgme..dylib`: VERSION and SOVERSION are unset.
- extgen's C++ writes into buffers without telling GameMaker how much: `buffer_set_used_size` before `buffer_copy`,
  `audio_queue_sound` and `buffer_save`.
- A glue function whose arguments differ from `code_gen/native/*_native.h` compiles: it is an overload. Only the link
  shows it, and the WebAssembly link does not; `make_web.py` checks the module's imports for that reason.
- iOS 27 simulators: a runtime made for one device ("iOS-27-2-iPhone19-4") creates only that model;
  `ct_ios_sim.sh` takes the general runtime.
