// GMChiptune: the few things the engine asks of libgme. This is the line between our code and the LGPL library.
//
// Natively, ct_gme_native.cpp answers them with libgme's own C interface (gme.h), from libgme as its own shared library
// (libgme.dll / libgme.dylib / libgme.so / libgme.framework). In a browser, tools/web/bridge.js answers them from libgme's own
// WebAssembly module (GMChiptune_libgme.js). Either way libgme can be swapped for another build of it: see the README.
//
// Handles are small numbers, not pointers, and texts are copied out: so the WebAssembly bridge can pass them between the two
// modules, each with its own memory.
#pragma once

extern "C"
{
    // A handle > 0, or 0 (the reason: ctb_text(kCtbError))
    int ctb_open(const void* data, int size, int rate);
    void ctb_delete(int h);
    int ctb_track_count(int h);
    int ctb_voice_count(int h);
    // out: length, intro, loop, play, fade (milliseconds, -1 = unknown). 0 = ok
    int ctb_info(int h, int track, int* out5);
    // 0 = ok
    int ctb_start(int h, int track);
    // samples: left and right count one each. 0 = ok
    int ctb_play(int h, short* out, int samples);
    int ctb_seek_scaled(int h, int msec);
    int ctb_tell_scaled(int h);
    int ctb_ended(int h);
    void ctb_set_fade(int h, int start_msec, int length_msec);
    void ctb_set_tempo(int h, double tempo);
    void ctb_mute(int h, int mask);
    void ctb_set_stereo(int h, double depth);
    void ctb_ignore_silence(int h, int ignore);
    // out: treble, bass
    void ctb_get_eq(int h, double* out2);
    void ctb_set_eq(int h, double treble, double bass);
    void ctb_accuracy(int h, int on);
    void ctb_autoload(int h, int on);
    // 0 = ok
    int ctb_load_m3u(int h, const void* data, int size);
    // The type of a file by its first 4 bytes ("NSF", "VGZ"... upper case), "" if none. Returns the length
    int ctb_identify(const void* header4, char* out, int cap);
    // A text (see CtbText) into out, cut at cap - 1 bytes and ended with 0. Returns its length
    int ctb_text(int kind, int h, int index, char* out, int cap);
}

enum CtbText
{
    kCtbError = 0,      // why the last ctb_open, ctb_start, ctb_play, ctb_seek_scaled or ctb_load_m3u failed
    kCtbSystem = 1,     // of h: "Nintendo NES"
    kCtbVoice = 2,      // the name of voice index
    kCtbWarning = 3,    // of h
    kCtbVersion = 4,    // of libgme: "0.6.6"
    kCtbExtensions = 5, // the file types this build of libgme has: "nsf;spc..."
    kCtbSong = 10,      // track index's titles: song, game, author, copyright, comment, dumper
    kCtbGame = 11,
    kCtbAuthor = 12,
    kCtbCopyright = 13,
    kCtbComment = 14,
    kCtbDumper = 15
};
