// GMChiptune: ct_gme.h on libgme's C interface. libgme is linked as its own shared library (LGPL-2.1: a game can swap it).
// In a browser this file is compiled into libgme's own WebAssembly module (GMChiptune_libgme.js, CT_LIBGME_MODULE), not into
// GMChiptune's: tools/web/bridge.js passes each ctb_* call from one module to the other.
#if !defined(__EMSCRIPTEN__) || defined(CT_LIBGME_MODULE)

#include "ct_gme.h"

#include <gme/gme.h>

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

namespace
{
std::vector<Music_Emu*> g_emus(1, nullptr); // handle = index; 0 is never one
std::string g_error;

Music_Emu* emu(int h) { return h > 0 && h < static_cast<int>(g_emus.size()) ? g_emus[static_cast<size_t>(h)] : nullptr; }

int result(gme_err_t err)
{
    if (!err)
        return 0;
    g_error = err;
    return 1;
}

int copy(const char* s, char* out, int cap)
{
    if (!out || cap <= 0)
        return 0;
    const int n = s ? static_cast<int>(std::min<size_t>(std::strlen(s), static_cast<size_t>(cap - 1))) : 0;
    if (n)
        std::memcpy(out, s, static_cast<size_t>(n));
    out[n] = 0;
    return n;
}
} // namespace

extern "C"
{

int ctb_open(const void* data, int size, int rate)
{
    Music_Emu* e = nullptr;
    if (result(gme_open_data(data, size, &e, rate)))
        return 0;
    for (size_t i = 1; i < g_emus.size(); i++)
        if (!g_emus[i])
        {
            g_emus[i] = e;
            return static_cast<int>(i);
        }
    g_emus.push_back(e);
    return static_cast<int>(g_emus.size() - 1);
}

void ctb_delete(int h)
{
    if (Music_Emu* e = emu(h))
    {
        gme_delete(e);
        g_emus[static_cast<size_t>(h)] = nullptr;
    }
}

int ctb_track_count(int h) { return emu(h) ? gme_track_count(emu(h)) : 0; }
int ctb_voice_count(int h) { return emu(h) ? gme_voice_count(emu(h)) : 0; }

int ctb_info(int h, int track, int* out5)
{
    gme_info_t* info = nullptr;
    if (!emu(h) || result(gme_track_info(emu(h), &info, track)))
        return 1;
    out5[0] = info->length;
    out5[1] = info->intro_length;
    out5[2] = info->loop_length;
    out5[3] = info->play_length;
    out5[4] = info->fade_length;
    gme_free_info(info);
    return 0;
}

int ctb_start(int h, int track) { return emu(h) ? result(gme_start_track(emu(h), track)) : 1; }
int ctb_play(int h, short* out, int samples) { return emu(h) ? result(gme_play(emu(h), samples, out)) : 1; }
int ctb_seek_scaled(int h, int msec) { return emu(h) ? result(gme_seek_scaled(emu(h), msec)) : 1; }
int ctb_tell_scaled(int h) { return emu(h) ? gme_tell_scaled(emu(h)) : 0; }
int ctb_ended(int h) { return emu(h) ? gme_track_ended(emu(h)) : 1; }

void ctb_set_fade(int h, int start_msec, int length_msec)
{
    if (emu(h))
        gme_set_fade_msecs(emu(h), start_msec, length_msec);
}
void ctb_set_tempo(int h, double tempo)
{
    if (emu(h))
        gme_set_tempo(emu(h), tempo);
}
void ctb_mute(int h, int mask)
{
    if (emu(h))
        gme_mute_voices(emu(h), mask);
}
void ctb_set_stereo(int h, double depth)
{
    if (emu(h))
        gme_set_stereo_depth(emu(h), depth);
}
void ctb_ignore_silence(int h, int ignore)
{
    if (emu(h))
        gme_ignore_silence(emu(h), ignore);
}
void ctb_get_eq(int h, double* out2)
{
    gme_equalizer_t eq{};
    if (emu(h))
        gme_equalizer(emu(h), &eq);
    out2[0] = eq.treble;
    out2[1] = eq.bass;
}
void ctb_set_eq(int h, double treble, double bass)
{
    if (!emu(h))
        return;
    gme_equalizer_t eq{};
    gme_equalizer(emu(h), &eq);
    eq.treble = treble;
    eq.bass = bass;
    gme_set_equalizer(emu(h), &eq);
}
void ctb_accuracy(int h, int on)
{
    if (emu(h))
        gme_enable_accuracy(emu(h), on);
}
void ctb_autoload(int h, int on)
{
    if (emu(h))
        gme_set_autoload_playback_limit(emu(h), on);
}

int ctb_load_m3u(int h, const void* data, int size) { return emu(h) ? result(gme_load_m3u_data(emu(h), data, size)) : 1; }

int ctb_identify(const void* header4, char* out, int cap) { return copy(gme_identify_header(header4), out, cap); }

int ctb_text(int kind, int h, int index, char* out, int cap)
{
    Music_Emu* e = emu(h);
    switch (kind)
    {
    case kCtbError:
        return copy(g_error.c_str(), out, cap);
    case kCtbSystem:
        return copy(e ? gme_type_system(gme_type(e)) : "", out, cap);
    case kCtbVoice:
        return copy(e && index >= 0 && index < gme_voice_count(e) ? gme_voice_name(e, index) : "", out, cap);
    case kCtbWarning:
        return copy(e ? gme_warning(e) : "", out, cap);
    case kCtbVersion:
    {
        char v[32];
        std::snprintf(v, sizeof v, "%d.%d.%d", GME_VERSION >> 16, (GME_VERSION >> 8) & 0xFF, GME_VERSION & 0xFF);
        return copy(v, out, cap);
    }
    case kCtbExtensions:
    {
        std::string all;
        for (gme_type_t const* t = gme_type_list(); *t; t++)
        {
            std::string x = gme_type_extension(*t);
            for (char& c : x)
                c = static_cast<char>(c >= 'A' && c <= 'Z' ? c + 32 : c);
            all += (all.empty() ? "" : ";") + x;
            if (x == "vgm")
                all += ";vgz";
        }
        return copy(all.c_str(), out, cap);
    }
    default:
        break;
    }
    if (kind < kCtbSong || kind > kCtbDumper || !e)
        return copy("", out, cap);
    gme_info_t* info = nullptr;
    if (gme_track_info(e, &info, index))
        return copy("", out, cap);
    const char* fields[] = {info->song, info->game, info->author, info->copyright, info->comment, info->dumper};
    const int n = copy(fields[kind - kCtbSong], out, cap);
    gme_free_info(info);
    return n;
}

} // extern "C"

#endif
