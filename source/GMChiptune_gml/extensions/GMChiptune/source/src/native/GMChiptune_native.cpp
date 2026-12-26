// GMChiptune extension: the GML functions (declarations generated from spec.gmidl in code_gen/native). They check what they are
// given and change nothing when it is wrong. The engine is in src/core.
#include "GMChiptune_native.h"

#include "ct_music.h"
#include "web.h"

#include <algorithm>
#include <cmath>
#include <exception>
#include <map>
#include <memory>
#include <new>

using gm::wire::GMBuffer;
using ct::Music;

#define GMCHIPTUNE_VERSION "1.0.0"

namespace
{

enum Error { kOk = 0, kNoMusic = -1, kInvalidArgument = -2, kFailed = -3 };

std::map<int, std::unique_ptr<Music>>& all()
{
    static std::map<int, std::unique_ptr<Music>> m;
    return m;
}
int g_next = 0;
std::string g_error;

int ok()
{
    g_error.clear();
    return kOk;
}
int fail(int code, const std::string& why)
{
    g_error = why;
    return code;
}
int bad(const char* why) { return fail(kInvalidArgument, why); }

Music* find(double id)
{
    if (id >= 1 && id <= 2147483647.0 && id == std::floor(id))
    {
        const auto it = all().find(static_cast<int>(id));
        if (it != all().end())
        {
            g_error.clear();
            return it->second.get();
        }
    }
    g_error = "no such music: chiptune_load gives one, chiptune_free ends it";
    return nullptr;
}

bool good(double x) { return std::isfinite(x); }

// Nothing may be thrown through GameMaker
template <class T, class F>
T guard(T otherwise, F f)
{
    try
    {
        return f();
    } catch (const std::bad_alloc&)
    {
        g_error = "not enough memory";
    } catch (const std::exception& e)
    {
        g_error = e.what();
    } catch (...)
    {
        g_error = "GMChiptune failed";
    }
    return otherwise;
}

unsigned char* bytesOf(const GMBuffer& b) { return static_cast<unsigned char*>(static_cast<void*>(b.data())); }
// A part of a buffer, from optional offset and size. nullptr = not there
unsigned char* part(const GMBuffer& b, std::optional<double> offset, std::optional<double> size, std::size_t& n)
{
    const double length = static_cast<double>(b.length()), from = offset.value_or(0), count = size.value_or(length - from);
    if (!good(from) || !good(count) || from < 0 || count < 0 || from + count > length || from != std::floor(from) || count != std::floor(count))
    {
        bad("offset and size go beyond the buffer");
        return nullptr;
    }
    n = static_cast<std::size_t>(count);
    return bytesOf(b) + static_cast<std::size_t>(from);
}

int done(Music* m, bool worked)
{
    if (worked)
        return ok();
    return fail(kFailed, m->error());
}

} // namespace

std::string chiptune_get_version() { return GMCHIPTUNE_VERSION; }
std::string chiptune_library_version() { return guard(std::string(), [] { return ct::libraryVersion(); }); }
bool chiptune_is_ready() { return true; }
std::int32_t chiptune_preferred_rate() { return webRate(); }
std::string chiptune_last_error() { return g_error; }
std::string chiptune_extensions() { return guard(std::string(), [] { return ct::extensions(); }); }
void chiptune_shutdown() { all().clear(); }

std::string chiptune_probe(GMBuffer buffer, std::optional<double> offset, std::optional<double> size)
{
    std::size_t n = 0;
    const unsigned char* p = part(buffer, offset, size, n);
    if (!p)
        return "";
    n = std::min<std::size_t>(n, 4096); // the start is enough
    webReading(p, n);
    ok();
    return guard(std::string(), [&] { return ct::probe(p, n); });
}

double chiptune_load_buffer(GMBuffer buffer, std::optional<double> offset, std::optional<double> size)
{
    std::size_t n = 0;
    const unsigned char* p = part(buffer, offset, size, n);
    if (!p)
        return 0;
    if (n == 0)
    {
        bad("the buffer is empty");
        return 0;
    }
    webReading(p, n);
    return guard(0.0, [&] {
        auto m = std::make_unique<Music>();
        if (!m->open(p, n, webRate()))
        {
            fail(kFailed, m->error());
            return 0.0;
        }
        // numbers are not used again for a long time: a stale one finds nothing
        do
            g_next = g_next >= 2147483647 ? 1 : g_next + 1;
        while (all().count(g_next));
        all()[g_next] = std::move(m);
        ok();
        return static_cast<double>(g_next);
    });
}

std::int32_t chiptune_load_playlist(double music, GMBuffer buffer, std::optional<double> offset, std::optional<double> size)
{
    Music* m = find(music);
    if (!m)
        return kNoMusic;
    std::size_t n = 0;
    const unsigned char* p = part(buffer, offset, size, n);
    if (!p)
        return kInvalidArgument;
    if (n == 0)
        return bad("the buffer is empty");
    webReading(p, n);
    return guard(static_cast<int>(kFailed), [&] { return done(m, m->loadPlaylist(p, n)); });
}

bool chiptune_free(double music)
{
    if (!find(music))
        return false;
    all().erase(static_cast<int>(music));
    return true;
}

bool chiptune_exists(double music)
{
    const bool there = find(music) != nullptr;
    g_error.clear();
    return there;
}

std::int32_t chiptune_count() { return static_cast<std::int32_t>(all().size()); }

std::int32_t chiptune_track_count(double music)
{
    Music* m = find(music);
    return m ? m->tracks() : 0;
}

gm_structs::ChiptuneInfo chiptune_get_info(double music, std::optional<std::int32_t> track)
{
    gm_structs::ChiptuneInfo r{};
    r.length = r.intro_length = r.loop_length = -1;
    Music* m = find(music);
    if (!m)
        return r;
    const int t = track.value_or(m->track());
    if (t < 0 || t >= m->tracks())
    {
        bad("no such track: they go from 0 to chiptune_track_count() - 1");
        return r;
    }
    return guard(r, [&] {
        const ct::Info i = m->info(t);
        r.system = i.system;
        r.game = i.game;
        r.song = i.song;
        r.author = i.author;
        r.copyright = i.copyright;
        r.comment = i.comment;
        r.dumper = i.dumper;
        r.length = i.length;
        r.intro_length = i.intro;
        r.loop_length = i.loop;
        r.play_length = i.play;
        r.fade_length = i.fade;
        r.track = i.track;
        r.tracks = i.tracks;
        r.voices = i.voices;
        return r;
    });
}

std::string chiptune_get_warning(double music)
{
    Music* m = find(music);
    return m ? m->warning() : "";
}

std::int32_t chiptune_start_track(double music, std::int32_t track)
{
    Music* m = find(music);
    if (!m)
        return kNoMusic;
    if (track < 0 || track >= m->tracks())
        return bad("no such track: they go from 0 to chiptune_track_count() - 1");
    return guard(static_cast<int>(kFailed), [&] { return done(m, m->startTrack(track)); });
}

std::int32_t chiptune_get_track(double music)
{
    Music* m = find(music);
    return m ? m->track() : -1;
}

std::int32_t chiptune_set_option(double music, std::int32_t option, double value)
{
    Music* m = find(music);
    if (!m)
        return kNoMusic;
    if (option < 0 || option >= ct::kOptions)
        return bad("no such option: a ChiptuneOption");
    return guard(static_cast<int>(kFailed), [&] { return m->setOption(option, value) ? ok() : bad(m->error().c_str()); });
}

double chiptune_get_option(double music, std::int32_t option)
{
    Music* m = find(music);
    if (!m)
        return 0;
    if (option < 0 || option >= ct::kOptions)
    {
        bad("no such option: a ChiptuneOption");
        return 0;
    }
    return m->option(option);
}

std::int32_t chiptune_set_fade(double music, double start, double seconds)
{
    Music* m = find(music);
    if (!m)
        return kNoMusic;
    if (!good(start) || !good(seconds) || start > 86400 || seconds < 0 || seconds > 3600)
        return bad("start: seconds into the track (below 0 = no fade); seconds: 0 to 3600");
    m->setFade(start, seconds);
    return ok();
}

std::int32_t chiptune_render(double music, GMBuffer buffer, double offset, std::int32_t frames)
{
    Music* m = find(music);
    if (!m)
        return kNoMusic;
    if (frames < 0)
        return bad("frames go from 0");
    std::size_t n = 0;
    unsigned char* p = part(buffer, offset, static_cast<double>(frames) * 4, n);
    if (!p)
        return kInvalidArgument;
    if (static_cast<std::size_t>(offset) % 2 != 0)
        return bad("offset: a multiple of 2");
    return guard(static_cast<int>(kFailed), [&] {
        void* v = p;
        const int got = m->render(static_cast<std::int16_t*>(v), frames);
        if (got < 0)
            return fail(kFailed, m->error());
        webWritten(p, static_cast<std::size_t>(got) * 4);
        g_error.clear();
        return got;
    });
}

std::int32_t chiptune_sync(double music, double frames)
{
    Music* m = find(music);
    if (!m)
        return kNoMusic;
    if (!good(frames))
        return bad("frames: a number");
    m->sync(frames);
    return ok();
}

std::int32_t chiptune_drop_pending(double music)
{
    Music* m = find(music);
    if (!m)
        return kNoMusic;
    m->dropPending();
    return ok();
}

gm_structs::ChiptuneState chiptune_get_state(double music)
{
    gm_structs::ChiptuneState r{};
    Music* m = find(music);
    if (!m)
        return r;
    const ct::State s = m->state();
    r.track = s.track;
    r.seconds = s.seconds;
    r.rendered_seconds = s.renderedSeconds;
    r.rendered = s.rendered;
    r.heard = s.heard;
    r.finished = s.finished;
    r.ended = s.ended;
    r.fading = s.fading;
    return r;
}

bool chiptune_is_finished(double music)
{
    Music* m = find(music);
    return m ? m->finished() : true;
}

double chiptune_get_rendered(double music)
{
    Music* m = find(music);
    return m ? m->rendered() : 0;
}

double chiptune_seek(double music, double seconds)
{
    Music* m = find(music);
    if (!m)
        return 0;
    if (!good(seconds) || seconds < 0)
    {
        bad("seconds go from 0");
        return m->state().renderedSeconds;
    }
    return guard(0.0, [&] {
        const double at = m->seek(seconds);
        g_error = m->error();
        return at;
    });
}

std::int32_t chiptune_voice_count(double music)
{
    Music* m = find(music);
    return m ? m->voices() : 0;
}

std::string chiptune_voice_name(double music, std::int32_t voice)
{
    Music* m = find(music);
    if (!m)
        return "";
    if (voice < 0 || voice >= m->voices())
    {
        bad("no such voice: they go from 0 to chiptune_voice_count() - 1");
        return "";
    }
    return m->voiceName(voice);
}

std::int32_t chiptune_voice_mute(double music, std::int32_t voice, bool muted)
{
    Music* m = find(music);
    if (!m)
        return kNoMusic;
    const int count = m->voices();
    if (voice < -1 || voice >= count || voice > 30)
        return bad("no such voice: they go from 0 to chiptune_voice_count() - 1, -1 = all");
    const int bits = voice < 0 ? (count >= 31 ? 0x7FFFFFFF : (1 << count) - 1) : 1 << voice;
    m->setMask(muted ? m->mask() | bits : m->mask() & ~bits);
    return ok();
}

bool chiptune_voice_is_muted(double music, std::int32_t voice)
{
    Music* m = find(music);
    if (!m)
        return false;
    if (voice < 0 || voice >= m->voices() || voice > 30)
    {
        bad("no such voice: they go from 0 to chiptune_voice_count() - 1");
        return false;
    }
    return (m->mask() >> voice) & 1;
}

std::int32_t chiptune_set_mute_mask(double music, std::int32_t mask)
{
    Music* m = find(music);
    if (!m)
        return kNoMusic;
    if (mask < 0)
        return bad("mask: bit n = voice n, from 0");
    m->setMask(mask);
    return ok();
}

std::int32_t chiptune_get_mute_mask(double music)
{
    Music* m = find(music);
    return m ? m->mask() : 0;
}
