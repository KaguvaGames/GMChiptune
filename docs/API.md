# GMChiptune API

Every function starts with `chiptune_`. Tracks and voices count from 0, times are in seconds. A function that can fail
returns a `ChiptuneError` (`Ok` = 0); `chiptune_last_error()` says why it failed.

Most games only need the first part: `chiptune_load`, `ChiptunePlayer` and the voice functions. The engine functions
under them are for your own players, for sound effects, and for tools.

## Contents

1. [Playing music](#1-playing-music)
2. [ChiptunePlayer](#2-chiptuneplayer)
3. [Tracks, information and playlists](#3-tracks-information-and-playlists)
4. [Options: tempo, loop, fade, gain, tone](#4-options-tempo-loop-fade-gain-tone)
5. [Voices](#5-voices)
6. [Jingles, sounds and WAV files](#6-jingles-sounds-and-wav-files)
7. [The engine: render, sync, seek](#7-the-engine-render-sync-seek)
8. [General functions](#8-general-functions)
9. [Errors](#9-errors)
10. [Formats](#10-formats)

## 1. Playing music

```gml
// Create
music = chiptune_load("level1.nsf", true);   // true: also read level1.m3u, if there is one
if (music == 0) show_debug_message(chiptune_last_error());
player = new ChiptunePlayer(music, { track: 3, loop: true });
player.play();

// Clean Up
player.destroy();                             // frees the music too
```

| Function | Returns | |
|---|---|---|
| `chiptune_load(path, [playlist=false])` | music number, or 0 | Opens an included file, or one in the save folder. With `playlist`, an `.m3u` with the same name next to it gives track names, times and order |
| `chiptune_load_buffer(buffer, [offset], [size])` | music number, or 0 | Opens music from bytes in a buffer. The buffer can be deleted right after |
| `chiptune_free(music)` | bool | |
| `chiptune_exists(music)` | bool | |
| `chiptune_count()` | int | How many are open |

A freshly opened music is ready at its first track (or the first track of the playlist).

**HTML5:** WebAssembly takes a moment to start. Wait for `chiptune_is_ready()` before the first `chiptune_load`, as
the demo does.

## 2. ChiptunePlayer

`new ChiptunePlayer(music, [options])` plays the music through one of GameMaker's audio queues, so gain, emitters,
buses and effects work as for any sound. It keeps the queue filled by itself every frame (with a time source) until
`destroy()`.

**Options** (all optional):

| Option | Default | |
|---|---|---|
| `track` | the current one | the track to start, from 0 |
| `loop` | false | true: the track never ends and goes round as in the game. false: its length, then a fade |
| `gain` | 1 | the sound's volume. You can change `player.gain` at any time |
| `ahead` | 0.15 | seconds of sound that wait in the queue, at least. Less means changes are heard sooner; more is safer on slow frames |
| `ahead_most` | 1 | `ahead` grows up to this when frames are slow |
| `priority` | 100 | of the sound |
| `emitter` | undefined | an audio emitter: a place in the world, or a bus with effects |
| `own_music` | true | `destroy()` frees the music too |

**Methods:**

| Method | |
|---|---|
| `play()` | From where it is. After the end, the track from its start |
| `stop()` | Silence at once, and back to the start of the track |
| `pause([pause=true])` | |
| `is_playing()`, `is_paused()` | |
| `seek(seconds)` | Goes to that second at once. Returns where it is |
| `start_track(track)` | Another track, from its start, at once. Returns a `ChiptuneError` |
| `position()` | What is heard now, in seconds into the track |
| `fade_in(seconds)` | From silence to full |
| `fade_out(seconds)` | To silence, then it stops |
| `fade(volume, seconds)` | To another volume (times `gain`) |
| `fill(seconds)` | Puts so many seconds into the queue now: before something that stops the game for a while, such as loading a room. The music goes on through it (not in browsers, where all sound stops with the game) |
| `destroy()` | Stops it, and frees the music unless `own_music` is false |

**Fields to read:** `gaps` (how often the queue ran empty), `waiting` (seconds of sound in the queue now: how long a
change takes until it is heard), `music`.

Changes to the music itself (tempo, mutes, options) are heard once what waits in the queue has played: 0.15 to 0.2
seconds with the defaults. `seek`, `stop` and `start_track` empty the queue and act at once.

## 3. Tracks, information and playlists

| Function | Returns | |
|---|---|---|
| `chiptune_track_count(music)` | int | |
| `chiptune_start_track(music, track)` | ChiptuneError | Starts that track from its beginning |
| `chiptune_get_track(music)` | int | |
| `chiptune_get_info(music, [track])` | ChiptuneInfo | Default: the track that plays |
| `chiptune_get_warning(music)` | string | What libgme found odd in the file, or "" |
| `chiptune_load_playlist(music, buffer, [offset], [size])` | ChiptuneError | An `.m3u` in libgme's style replaces the file's track list, titles and times, and starts its first track |

**ChiptuneInfo:** `system` ("Nintendo NES", "Super Nintendo"...), `game`, `song` (the track's title, "" where the
format has none), `author`, `copyright`, `comment`, `dumper`, `length`, `intro_length`, `loop_length` (seconds, -1 =
the file doesn't say), `play_length` and `fade_length` (how long it plays with Loop 0, and its fade), `track`,
`tracks`, `voices`.

A playlist line looks like `music.nsf::NSF,1,Title,2:30,,10`: file, type, track (from 1 in the file, as in most
playlists of this kind), title, length, loop and fade. NSF and other formats with many tracks and no names mostly
come with one.

## 4. Options: tempo, loop, fade, gain, tone

`chiptune_set_option(music, option, value)` and `chiptune_get_option(music, option)`:

| ChiptuneOption | Range | Default | |
|---|---|---|---|
| `Tempo` | 0.25 to 4 | 1 | Faster or slower; the pitch stays |
| `Gain` | 0 to 4 | 1 | Of the sound it makes (before GameMaker's gain) |
| `StereoDepth` | 0 to 1 | 0 | 0 = as the console had it. More = more room between the voices |
| `Loop` | 0 or 1 | 0 | 1 = never ends. 0 = the track's length, then a fade |
| `Fade` | seconds | the file's, else 8 | The fade at the end with Loop 0 |
| `Length` | seconds | 0 = the file's, else 150 | Until the fade with Loop 0 |
| `Treble` | -50 to 5 dB | 0 | 0 is the console's own sound |
| `Bass` | 1 to 16000 Hz | 15 | The lowest frequency it keeps |
| `Accuracy` | 0 or 1 | 0 | 1 = libgme's more exact emulation where it has one (slower) |
| `IgnoreSilence` | 0 or 1 | 0 | 1 = a track never ends by being silent. By default 6 seconds of silence end it |
| `SampleRate` | 8000 to 96000 | `chiptune_preferred_rate()` | Starts the track again. ChiptunePlayer sets it itself |

`chiptune_set_fade(music, start, seconds)` sets the fade at the end by hand: it begins `start` seconds into the
track and lasts `seconds`. `start` below 0 means no fade: the track goes on for ever. Setting `Loop`, `Length` or
`Fade` again goes back to the usual fade.

A track with Loop 0 ends when it reaches its length and fade. A file without a length plays 150 seconds (or
`Length`), then fades.

## 5. Voices

The voices are the channels of the sound chip: "Square 1", "Triangle", "DSP 3", "Wave"...

| Function | Returns | |
|---|---|---|
| `chiptune_voice_count(music)` | int | |
| `chiptune_voice_name(music, voice)` | string | |
| `chiptune_voice_mute(music, voice, muted)` | ChiptuneError | voice -1 = all. A muted voice goes on silently, so it comes back in the middle of its notes |
| `chiptune_voice_is_muted(music, voice)` | bool | |
| `chiptune_set_mute_mask(music, mask)` | ChiptuneError | All at once: bit n = voice n muted |
| `chiptune_get_mute_mask(music)` | int | |
| `chiptune_solo(music, voices)` | | Only these voices (a number or an array), or all again with `undefined` |

```gml
// the bass and drums only while the player hides
chiptune_solo(music, hiding ? [2, 3] : undefined);
```

## 6. Jingles, sounds and WAV files

| Function | Returns | |
|---|---|---|
| `chiptune_track_sound(music, track, [longest=60])` | ChiptuneSound or undefined | A whole track as a GameMaker sound, for a jingle or sound effect with no delay. Leaves the music at the start of that track |
| `chiptune_track_buffer(music, [longest=600])` | `{ buffer, frames, rate }` | The track from where it is, as `buffer_s16` stereo. Delete the buffer when done |
| `chiptune_track_wav(music, path, [longest=600])` | seconds | Writes the track from where it is into a .wav in the save folder |
| `chiptune_time_text(seconds)` | string | "3:05" |

**ChiptuneSound:** `.sound` plays like any sound (`audio_play_sound(s.sound, 0, false)`); `.destroy()` frees it.

`longest` matters with Loop 1: such a track never ends by itself.

## 7. The engine: render, sync, seek

ChiptunePlayer is written in GML on these; use them for a player of your own.

A track has two places: where the next sound is worked out (`chiptune_render`), and what is heard now (what
`chiptune_sync` says). Tempo, mutes and seeks act at the first; `chiptune_get_state` tells about the second.

| Function | Returns | |
|---|---|---|
| `chiptune_render(music, buffer, offset, frames)` | frames written, or ChiptuneError | Works out the next frames (left and right, `buffer_s16`) into the buffer at `offset` bytes. Fewer at the end of the track, then 0. Call `buffer_set_used_size` before you queue or copy the buffer |
| `chiptune_sync(music, frames)` | ChiptuneError | How many of the frames rendered so far were heard |
| `chiptune_drop_pending(music)` | ChiptuneError | Forget what was worked out and not heard: it never will be (after you emptied your queue) |
| `chiptune_get_state(music)` | ChiptuneState | |
| `chiptune_is_finished(music)` | bool | Same as `.finished`, without a struct |
| `chiptune_get_rendered(music)` | real | Same as `.rendered` |
| `chiptune_seek(music, seconds)` | seconds | To that time of the track, at tempo 1 |

**ChiptuneState:** `track`, `seconds` (where in the track, at tempo 1, as heard), `rendered_seconds`, `rendered`
(frames worked out so far; never goes back, also not after a seek), `heard` (frames heard), `finished` (the end was
worked out), `ended` (the end was heard), `fading`.

**Seeking** starts the track again and runs forward to the time, so the same time always gives the same sound however
it was reached. Most chips can't be wound back. A jump of a few minutes takes a moment (less than a second on a PC,
a few in a browser).

## 8. General functions

| Function | Returns | |
|---|---|---|
| `chiptune_get_version()` | "1.0.0" | |
| `chiptune_library_version()` | "0.6.6" | the libgme it was built with |
| `chiptune_is_ready()` | bool | HTML5: false for a moment while WebAssembly starts. True everywhere else |
| `chiptune_preferred_rate()` | int | The device's own rate where it is known (browsers), else 48000 |
| `chiptune_last_error()` | string | Why the last call failed, "" if it worked |
| `chiptune_extensions()` | string | "nsf;nsfe;spc;gbs;vgm;vgz;gym;hes;kss;ay;sap" |
| `chiptune_probe(buffer, [offset], [size])` | string | The type of these bytes ("nsf", "vgz"...), or "". Only reads the start: a file can look right and still be broken |
| `chiptune_shutdown()` | | Frees everything. GameMaker calls it at the end by itself |

## 9. Errors

| ChiptuneError | |
|---|---|
| `Ok` (0) | |
| `NoMusic` (-1) | This number is no music, or it was freed |
| `InvalidArgument` (-2) | A track, voice or value out of range |
| `Failed` (-3) | libgme refused: `chiptune_last_error()` has its words |

`chiptune_load` and `chiptune_load_buffer` return 0 on failure. A broken, cut or wrong file gives an error, never a
crash: the engine's tests open more than 2000 damaged files.

## 10. Formats

| File | System | Voices |
|---|---|---|
| .nsf, .nsfe | Nintendo NES / Famicom (with the VRC6, VRC7, FDS, MMC5, Namco 163 and Sunsoft 5B extra chips) | 5 and more |
| .spc | Super Nintendo | 8 |
| .gbs | Game Boy | 4 |
| .vgm, .vgz | Sega Master System, Game Gear, Mega Drive / Genesis (SN76489 and YM2612) | 4 to 10 |
| .gym | Sega Mega Drive / Genesis | 8 |
| .hes | NEC PC Engine / TurboGrafx-16 | 6 |
| .kss | MSX, also Sega Master System and Game Gear music in KSS form | 8 and more |
| .ay | ZX Spectrum, Amstrad CPC | 4 |
| .sap | Atari 8-bit (POKEY) | 4 |

Not supported: SID (Commodore 64; its emulators are GPL), the YM2413 (FM sound of the Japanese Master System: libgme
0.6.6 plays it silent), Game Boy Advance, and the NSFe `fade` chunk (libgme 0.6.6 ignores it: the default fade of 8
seconds is used, or the playlist's).

A .vgz is a gzip-packed .vgm: GMChiptune unpacks it itself (up to 64 MB unpacked).
