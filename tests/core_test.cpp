// GMChiptune's engine alone (src/core with libgme), without GameMaker.
//   core_test <folder of the test music> [more files...]
// Prints one line per check and "core: N passed, M failed". The checksums printed here are the ones the GML self-test expects.
#include "ct_music.h"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

static int g_pass = 0, g_fail = 0;
static void check(bool ok, const std::string& what)
{
    (ok ? g_pass : g_fail)++;
    std::printf("%s %s\n", ok ? "PASS" : "FAIL", what.c_str());
}

static std::vector<unsigned char> load(const std::string& path)
{
    std::vector<unsigned char> d;
    FILE* f = std::fopen(path.c_str(), "rb");
    if (!f)
        return d;
    unsigned char b[65536];
    size_t n;
    while ((n = std::fread(b, 1, sizeof b, f)) > 0)
        d.insert(d.end(), b, b + n);
    std::fclose(f);
    return d;
}

static uint32_t crc32(const void* data, size_t n, uint32_t crc = 0)
{
    static uint32_t table[256];
    if (!table[1])
        for (uint32_t i = 0; i < 256; i++)
        {
            uint32_t c = i;
            for (int k = 0; k < 8; k++)
                c = c & 1 ? 0xEDB88320u ^ (c >> 1) : c >> 1;
            table[i] = c;
        }
    crc = ~crc;
    const uint8_t* p = static_cast<const uint8_t*>(data);
    while (n--)
        crc = table[(crc ^ *p++) & 0xFF] ^ (crc >> 8);
    return ~crc;
}

// The first `seconds` at 44100 Hz, as GML's buffer_crc32 of buffer_s16 frames would see them (seed 0, CRC-32 of the bytes)
static uint32_t sound(ct::Music& m, double seconds, double* rms = nullptr, int* frames = nullptr)
{
    const int want = static_cast<int>(seconds * 44100);
    std::vector<int16_t> buf(static_cast<size_t>(want) * 2);
    int got = 0;
    while (got < want)
    {
        const int n = m.render(buf.data() + 2 * got, std::min(4410, want - got));
        if (n <= 0)
            break;
        got += n;
    }
    double sum = 0;
    for (int i = 0; i < got * 2; i++)
        sum += double(buf[size_t(i)]) * buf[size_t(i)];
    if (rms)
        *rms = got ? std::sqrt(sum / (got * 2.0)) : 0;
    if (frames)
        *frames = got;
    return crc32(buf.data(), size_t(got) * 4);
}

int main(int argc, char** argv)
{
    if (argc < 2)
    {
        std::printf("core_test <folder>\n");
        return 2;
    }
    const std::string dir = argv[1];
    std::printf("libgme %s, types %s\n", ct::libraryVersion().c_str(), ct::extensions().c_str());
    check(ct::extensions().find("nsf") != std::string::npos && ct::extensions().find("vgz") != std::string::npos, "extensions list nsf and vgz");

    const char* names[] = {"ct_theme.nsf", "ct_theme.nsfe", "ct_theme.gbs", "ct_theme.vgm", "ct_theme_sms.vgz", "ct_theme.gym",
                           "ct_theme.spc", "ct_theme.hes", "ct_theme.kss", "ct_theme.ay", "ct_theme.sap"};
    for (const char* name : names)
    {
        const std::vector<unsigned char> d = load(dir + "/" + name);
        check(!d.empty(), std::string(name) + " is there");
        if (d.empty())
            continue;
        const std::string type = ct::probe(d.data(), d.size());
        ct::Music m;
        const bool opened = m.open(d.data(), d.size(), 44100);
        check(opened, std::string(name) + " opens (" + type + ")" + (opened ? "" : ": " + m.error()));
        if (!opened)
            continue;
        const ct::Info info = m.info(0);
        std::printf("  %s | game \"%s\" song \"%s\" author \"%s\" | %d tracks, %d voices | length %.1f play %.1f fade %.1f\n",
                    info.system.c_str(), info.game.c_str(), info.song.c_str(), info.author.c_str(), info.tracks, info.voices,
                    info.length, info.play, info.fade);
        check(info.author == "Kaguva Games" || std::string(name).find(".hes") != std::string::npos ||
                  std::string(name).find(".kss") != std::string::npos || std::string(name).find(".gym") != std::string::npos,
              std::string(name) + " has its author");
        double rms = 0;
        const uint32_t c = sound(m, 3, &rms);
        std::printf("  crc %08x rms %.0f\n", c, rms);
        check(rms > 300, std::string(name) + " makes sound");
        // the same again from the start: the same bytes
        m.startTrack(0);
        check(sound(m, 3) == c, std::string(name) + " the same twice");
        // each voice alone, then all muted
        const int voices = m.voices();
        int sounding = 0;
        for (int v = 0; v < voices; v++)
        {
            m.setMask(~(1 << v) & ((1 << voices) - 1));
            m.startTrack(0);
            double r = 0;
            sound(m, 3, &r);
            if (r > 50)
                sounding++;
            std::printf("    voice %d %-10s %.0f\n", v, m.voiceName(v).c_str(), r);
        }
        check(sounding >= 2, std::string(name) + " at least 2 voices sound alone");
        m.setMask((1 << voices) - 1);
        m.startTrack(0);
        double silent = 0;
        sound(m, 2, &silent);
        check(silent < 2, std::string(name) + " all voices muted: silence (" + std::to_string(silent) + ")");
        m.setMask(0);
        // seek: forward then back gives the same as a fresh start at that point
        m.startTrack(0);
        const double at = m.seek(2.0);
        const uint32_t afterSeek = sound(m, 1);
        m.seek(0.5);
        m.seek(2.0);
        check(at > 1.9 && at < 2.1 && sound(m, 1) == afterSeek, std::string(name) + " seek is repeatable");
    }

    // Track info, playlist, the jingle's end, tempo, fade, loop, sample rate
    {
        std::vector<unsigned char> d = load(dir + "/ct_theme.nsfe");
        ct::Music m;
        m.open(d.data(), d.size(), 44100);
        check(m.tracks() == 2, "nsfe: 2 tracks");
        check(m.info(1).song == "Short Jingle (NSFe)", "nsfe: track 1 title");
        check(m.info(0).length > 15.9 && m.info(0).length < 16.1, "nsfe: track 0 is 16 s");
        // libgme 0.6.6 does not read the NSFe "fade" chunk: the file's fades are not seen, the default 8 s is used
        check(m.info(0).fade == 8, "nsfe: fade is the default 8 s");
        // the jingle ends by itself (silence)
        m.startTrack(1);
        int frames = 0;
        sound(m, 30, nullptr, &frames);
        check(m.finished() && frames < 44100 * 12, "nsfe: the jingle ends (" + std::to_string(frames / 44100.0) + " s)");
        // track 0 with Loop 0 ends exactly at length + fade
        m.startTrack(0);
        sound(m, 40, nullptr, &frames);
        check(m.finished() && frames == 44100 * 24, "nsfe: theme ends at 16 + 8 s (" + std::to_string(frames) + " frames)");
        // Loop 1: never ends
        m.setOption(ct::kLoop, 1);
        m.startTrack(0);
        sound(m, 40, nullptr, &frames);
        check(!m.finished() && frames == 44100 * 40, "nsfe: Loop 1 goes on past its length");
        m.setOption(ct::kLoop, 0);
        // a fade set by hand
        m.startTrack(0);
        m.setFade(1, 1);
        sound(m, 10, nullptr, &frames);
        check(m.finished() && frames == 44100 * 2, "nsfe: set_fade(1, 1) ends at 2 s");
        // tempo 2: twice as fast through the track
        m.setOption(ct::kTempo, 2);
        m.startTrack(0);
        sound(m, 1);
        const ct::State s = m.state();
        check(s.renderedSeconds > 1.99 && s.renderedSeconds < 2.01, "tempo 2: 1 s of sound is 2 s of the track");
        check(!m.setOption(ct::kTempo, 9), "tempo 9 is refused");
        m.setOption(ct::kTempo, 1);
        // heard position
        m.startTrack(0);
        const double before = m.state().rendered; // frames count up over the music's whole life
        sound(m, 1);
        m.sync(before + 22050);
        check(std::abs(m.state().seconds - 0.5) < 0.001 && !m.state().ended, "sync: half heard = 0.5 s");
        // sample rate: same music, other rate
        check(m.setOption(ct::kSampleRate, 22050) && m.option(ct::kSampleRate) == 22050, "sample rate 22050");
        check(m.setOption(ct::kGain, 0.5), "gain 0.5");
        double half = 0, full = 0;
        m.startTrack(0);
        sound(m, 2, &half);
        m.setOption(ct::kGain, 1);
        m.startTrack(0);
        sound(m, 2, &full);
        check(std::abs(half * 2 - full) < full * 0.01, "gain 0.5 halves the sound");
    }
    {
        std::vector<unsigned char> d = load(dir + "/ct_theme.nsf"), pl = load(dir + "/ct_theme.m3u");
        ct::Music m;
        m.open(d.data(), d.size(), 44100);
        check(m.info(0).song.empty(), "nsf: no track titles of its own");
        check(m.loadPlaylist(pl.data(), pl.size()), "nsf: playlist loads");
        check(m.info(0).song == "Theme from the playlist" && m.info(1).song == "Jingle from the playlist", "playlist titles");
        check(m.info(0).length == 16 && m.info(0).fade == 2, "playlist times");
    }
    // Broken input never crashes
    {
        std::vector<unsigned char> junk(3000);
        for (size_t i = 0; i < junk.size(); i++)
            junk[i] = static_cast<unsigned char>(i * 7 + 3);
        ct::Music m;
        check(!m.open(junk.data(), junk.size(), 44100) && !m.error().empty(), "junk is refused: " + m.error());
        std::vector<unsigned char> gz = load(dir + "/ct_theme_sms.vgz");
        gz.resize(gz.size() / 2);
        ct::Music m2;
        check(!m2.open(gz.data(), gz.size(), 44100), "half a .vgz is refused: " + m2.error());
        int crashes = 0;
        for (const char* name : names)
        {
            std::vector<unsigned char> d = load(dir + "/" + name);
            for (int k = 0; k < 40 && !d.empty(); k++)
            {
                std::vector<unsigned char> b = d;
                for (int j = 0; j < 8; j++)
                    b[(size_t(k) * 7919 + size_t(j) * 104729) % b.size()] ^= static_cast<unsigned char>(0x5A + j);
                if (k % 4 == 0)
                    b.resize(b.size() * size_t(k + 1) / 41);
                ct::Music x;
                if (std::getenv("CT_TRACE"))
                    std::fprintf(stderr, "damaged %s k=%d size=%zu\n", name, k, b.size());
                if (x.open(b.data(), b.size(), 44100))
                    sound(x, 0.5);
            }
        }
        check(crashes == 0, "440 damaged files: no crash");
    }
    std::printf("core: %d passed, %d failed\n", g_pass, g_fail);
    return g_fail ? 1 : 0;
}
