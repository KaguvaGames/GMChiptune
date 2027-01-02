# GMChiptune

Music of old consoles and computers for GameMaker: .nsf and .nsfe (NES), .spc (Super Nintendo), .gbs (Game Boy), .vgm,
.vgz and .gym (Master System, Game Gear, Mega Drive), .hes (PC Engine), .kss (MSX), .ay (ZX Spectrum) and .sap
(Atari 8-bit). It plays them by emulating their sound chips with [game_music_emu](https://github.com/libgme/game-music-emu)
(libgme) 0.6.6. A whole soundtrack of an NES game is often less than 30 KB. Every function starts with `chiptune_`.

- **Play:** any number of tracks at once, track lists and titles (also from .m3u playlists), seek, tempo without a
  change of pitch, loop for ever or play the track's length and fade, fade in and out.
- **Every voice of the chip on its own:** mute or solo the square waves, the triangle, the drums...: music that
  changes with the game.
- **GameMaker's own audio:** the sound goes through an audio queue, so gain, emitters, buses and effects work. A
  player in GML keeps it filled, and fills more when frames are slow.
- **Tracks as sounds, buffers or WAV files,** for jingles and effects with no delay.

```gml
// Create
music = chiptune_load("level1.nsf");
player = new ChiptunePlayer(music, { track: 3, loop: true });
player.play();

// when the boss comes: only the drums and the bass
chiptune_solo(music, [2, 3]);

// Clean Up
player.destroy();
```

**[docs/API.md](docs/API.md)** has every function. [docs/HANDOFF.md](docs/HANDOFF.md) is for developers: how it is
built and tested.

![One tune, four chips: the first page of the demo](docs/pictures/room.jpg)

## When to use it

**A good choice for:**

- Real console music files, such as .nsf, .spc and .vgm: 60 seconds of our NES theme are 3.1 KB, against 400 KB as mono OGG.
- Retro games that mute or solo single voices of the sound chip while they play, for example only drums and bass for a boss.

**Better with something else:**

- Finished songs that never change: play an OGG with GameMaker's audio_play_sound, with no emulator and no LGPL rules to follow.
- Closed games on the App Store whose publisher wants no licence doubt: the LGPL question there was never settled.
- Several Mega Drive tracks at once on slow devices: each takes about 5% of a processor core, so turn them into sounds first.

## Status

Version 1.0.0, 2026-12-25, GameMaker runtime 2024.14.4.268. The demo tests itself with 334 checks, among them a
checksum of 3 seconds of every format: the same file gives the same samples, bit for bit, on every platform below.
(The runs with 314 were before the 9 checks of the speed part, and those with 323 before 6 checks of sounds made after
another one was freed, and those with 329 before the checks of the demo's own shaders and tunes.)

| Platform | Self-test | Where |
|---|---|---|
| Windows x64 | 334 passed, 0 failed | a PC, 2027-01-02 |
| macOS (universal: Apple processor and Intel) | 334 passed, 0 failed | a Mac mini (Apple processor), 2027-01-02 |
| Linux x64 | 334 passed, 0 failed | Ubuntu 24.04, a virtual machine, 2027-01-02 |
| HTML5 | 334 passed, 0 failed | Edge without a window, 2027-01-02 |
| Android (arm64, armv7, x86_64) | 314 passed, 0 failed | emulator, Android 15, arm64 |
| iOS | 314 passed, 0 failed | iPhone 17 simulator, iOS 27.2 |
| iOS, real phone | 323 passed, 0 failed (silent) | iPhone 13; libgme as its own embedded framework |
| Android, real phone | 323 passed, 0 failed (silent) | Pixel 9 |

The engine alone has 110 more checks (with sanitizers on the Mac, and the same checksums on Linux and in WebAssembly),
among them more than 2000 broken or cut files: an error, never a crash.

**Not tried:** other phones, Intel Macs, YYC, Firefox and Safari, and music files of real games (the test files were
written for this repository; ripped game music is not ours to share). Nobody has listened to it: the sound was
checked by numbers, silently.

**Size:** 0.36 MB on Windows, 0.8 MB on Linux, 0.9 MB on a phone's arm64 processor, 1 MB on the Mac (two processors),
0.2 MB in a browser (gzipped: 0.14 MB).

## Speed and size

Milliseconds to work out one second of music at 48000 Hz stereo, measured by the demo's self-test (5 runs of 10 seconds,
the middle one). Lower is faster.

| Music | Pixel 9 | iPhone 13 | Mac mini (M1) |
|---|---|---|---|
| NES (.nsf) | 1.1 ms | 0.95 ms | 0.30 ms |
| Game Boy (.gbs) | 1.4 ms | 1.1 ms | 0.80 ms |
| Super Nintendo (.spc) | 4.1 ms | 3.4 ms | 3.6 ms |
| Mega Drive FM (.vgm) | 51 ms | 42 ms | 46 ms |

Size: the demo's NES theme plays 60 seconds from a 3.1 KB .nsf. The same 60 seconds as OGG Vorbis are 400 KB in mono
(53 kbps) or 689 KB in stereo (94 kbps). `tests/bench.sh` measures the engine alone, without GameMaker.

The Mega Drive's FM chip is emulated cycle by cycle (the "Nuked" core, the only one under the LGPL): about 5% of one
core for one track, on the Mac and on both phones. Play one such track at a time on slow devices, or make it a
sound with `chiptune_track_sound` first. The others cost little.

## The demo

The project in `source/GMChiptune_gml` starts with **One tune, four chips**: an old television, four cartridges and one tune,
written for the NES, the Game Boy, the Mega Drive and the Super Nintendo. Change the cartridge while it plays, and touch a
little monster to silence its voice.

Three more pages show what a game can do with the voices of a tune (keys or touch, and "Back to menu"):

- **The concert:** every voice has its own musician, its own lamp and its own part of the wall, which shows that voice's
  sound. Silence one, let one play alone, or change the tempo without changing the notes.
- **Waves:** a landscape made of the last seconds of sound of every voice.
- **The run:** a small game where every gem brings back one voice and some colour, and a monster leaves only bass and drums until you beat it.

A voice's picture comes from a second copy of the same player in which only that voice plays. The heights of the waves are
made to fill their place, so they show the shape of the sound, not how loud it is.

Start the game with the environment variable `GMCHIPTUNE_SHOW` set to `voices`, `four`, `super`, `band`, `solo`, `boy`,
`waves`, `gems` or `boss`, and it saves that scene as raw pictures (1920x1080, 60 for each second) with exactly their sound
(`sound.wav`) in the folder `chiptune_show` of the save folder.

![The player of the demo](docs/pictures/player.png)

Then a player with every test file, track list, seek bar, tempo and volume, fades
and a button for every voice; and the self-test. The test music was written by `tools/music/make_chips.py` for
GMChiptune, and so were the three tunes of the pages, "Four Chips", "Night Lights" and "Little Hero"
(`tools/music/make_room_tune.py`), all given to the public domain.

## Know before you use it

- **Music of games belongs to whoever made it.** Most .nsf and .spc files on the internet are ripped from commercial
  games: don't ship them in your game without the rights. Write your own (FamiTracker, FamiStudio, Furnace, Deflemask
  and others save .nsf or .vgm), or use music whose licence allows it.
- A change to the music (tempo, mutes) is heard after what waits in the queue: 0.15 to 0.2 seconds. Seek, stop and
  another track act at once.
- In browsers the sound stops whenever the game stands still, as all of GameMaker's sound does there.
- Not supported: SID (Commodore 64: its emulators are GPL), the YM2413 FM chip (libgme 0.6.6 plays it silent), Game
  Boy Advance and later systems.

## Licence

GMChiptune's own code (the GML, the C++ glue, the tools) has a free licence ([LICENSE](LICENSE)): use it for anything,
also in games that you sell, if your game shows this line in its credits:

    Uses GMChiptune by Kaguva

libgme is not ours, and has its own licence: the **GNU Lesser General Public License 2.1** (LGPL). The next section
says what that means for your game. [LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt) has every licence text.

## libgme and the LGPL

The LGPL lets you use libgme in a closed, paid game, as long as the people who get your game can **replace libgme
with another version of it**, and are told that it is there. GMChiptune is built for that: on every platform libgme is a
file of its own, and GMChiptune's glue reaches it only through libgme's public C functions (`gme.h`).

**What your game has to do** (this is a summary, not legal advice; the licence text decides):

1. Say that it uses libgme, under the LGPL 2.1, for example in the credits: *"Uses game_music_emu (libgme), licensed
   under the GNU LGPL 2.1."* Ship the licence text with the game (LICENSE-THIRD-PARTY.txt has it).
2. Ship libgme as the separate file GMChiptune puts there. Don't link it into your own program.
3. Make libgme's source available: the unchanged source and the build files are in this repository
   (`source/GMChiptune_gml/extensions/GMChiptune/source/third_party/libgme`, [VERSION.txt](source/GMChiptune_gml/extensions/GMChiptune/source/third_party/libgme/VERSION.txt)
   has the download and its checksum). A link to it, or to libgme's own release, next to the notice is the usual way.
   If you change libgme, your changes are LGPL too.
4. Your game's licence must not forbid changing libgme for one's own use, or the reverse engineering needed to debug
   such a change.

**Where libgme is, and how to replace it:**

| Platform | libgme | How to replace it |
|---|---|---|
| Windows | `libgme.dll` next to the game | Any 64-bit build of libgme 0.6.x with the same C functions, named `libgme.dll` |
| macOS | `libgme.dylib` in the app's Contents/Resources, next to `libGMChiptune.dylib` (found through `@rpath`) | A universal (or matching) `libgme.dylib`; sign the app again |
| Linux | `libgme.so` next to `libGMChiptune.so` (found through `$ORIGIN`) | A 64-bit `libgme.so` (the file name counts, not its soname) |
| Android | `lib/<abi>/libgme.so` in the APK or bundle | Put other `libgme.so` files in the package (Android Studio, or apktool) and sign it again |
| iOS | `libgme.framework`, a dynamic framework embedded in the app (from `iOSSourceFromMac/libgme.zip`) | Another `libgme.framework`, then sign the app again (see below) |
| HTML5 | `html5game/GMChiptune_libgme.js`: libgme as a WebAssembly module of its own | Build another with `tools/web/build_wasm.sh` (`ONLY=libgme`) and `tools/web/make_web.py --libgme`, and replace that one file |

To build libgme the way GMChiptune does: `third_party/CMakeLists.txt` (desktop and Android, with the scripts in
`tools/`), `tools/mac/ct_ios_libgme.sh` (iOS) and `tools/web/build_wasm.sh` (HTML5). libgme's own CMake build works
too (`-DBUILD_SHARED_LIBS=ON`); GMChiptune needs its `gme_*` functions and nothing else.

**iOS.** GameMaker links an extension's code into the app statically, which under the LGPL would mean shipping your
game's object files so that it can be linked again. GMChiptune avoids that: libgme is a dynamic framework of its own
(`libgme.xcframework`, embedded and signed like the frameworks of other SDKs), and only GMChiptune's own glue code is
linked into the program. Someone who has your app can put another libgme.framework in it and sign it with their own
certificate. **One thing remains open:** many people think the App Store's terms of use (one Apple account, no
copying of the app) add limits that the LGPL forbids. This was argued over GPL apps and never settled for the LGPL.
Apps with LGPL libraries in dynamic frameworks are common on the App Store, but if you or your publisher want no doubt
at all, leave libgme out of your iOS build (GMChiptune then has no sound there), or ask the libgme authors.

**HTML5.** In a browser there is no shared library, so libgme is a separate WebAssembly module in its own file,
`GMChiptune_libgme.js`. It holds libgme and `ct_gme_native.cpp`, the small adapter that gives GMChiptune its
functions; that file as a whole is under the LGPL 2.1 (the adapter's source is in this repository). GMChiptune's own
module, `GMChiptune.js`, holds no libgme code: it calls the other module through the browser. Replacing
`GMChiptune_libgme.js` with your own build replaces libgme.

**Left out:** SID, because its emulators (libsidplayfp, resid) are GPL, which would make your whole game GPL. And
libgme's MAME YM2612 core (GPL): GMChiptune uses libgme's "Nuked" core instead (LGPL), and the MAME file is not in
this repository.

## Support

GMChiptune is free, also in games that you sell. If it helps your game, you can support Kaguva on Ko-fi:
https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.
