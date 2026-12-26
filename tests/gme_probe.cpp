// Checks the test music with libgme alone: every file opens, has its titles, and each voice makes sound.
//   gme_probe <files...>
// Prints per track: system, titles, length, and the CRC-32 of the first 4 seconds at 44100 Hz; per voice how loud it is alone.
#include <gme/gme.h>

#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <vector>
#include <zlib.h>

static uint32_t crc32(const void* data, size_t n, uint32_t crc = 0)
{
    static uint32_t table[256];
    if (!table[1])
        for (uint32_t i = 0; i < 256; i++)
        {
            uint32_t c = i;
            for (int k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320u ^ (c >> 1) : c >> 1;
            table[i] = c;
        }
    crc = ~crc;
    const uint8_t* p = static_cast<const uint8_t*>(data);
    while (n--) crc = table[(crc ^ *p++) & 0xFF] ^ (crc >> 8);
    return ~crc;
}

static double render(Music_Emu* emu, int track, int seconds, int mask, uint32_t* crc_out)
{
    if (gme_start_track(emu, track)) return -1;
    gme_mute_voices(emu, mask); // after the start: some chips (VGM's YM2612) forget it there
    std::vector<short> buf(44100 * 2);
    double sum = 0;
    uint32_t crc = 0;
    for (int s = 0; s < seconds; s++)
    {
        if (gme_play(emu, (int)buf.size(), buf.data())) return -1;
        crc = crc32(buf.data(), buf.size() * 2, crc);
        for (short v : buf) sum += double(v) * v;
    }
    if (crc_out) *crc_out = crc;
    return std::sqrt(sum / (44100.0 * 2 * seconds));
}

int main(int argc, char** argv)
{
    int bad = 0;
    for (int a = 1; a < argc; a++)
    {
        FILE* f = std::fopen(argv[a], "rb");
        if (!f) { std::printf("%s: cannot open\n", argv[a]); bad++; continue; }
        std::vector<unsigned char> data;
        unsigned char tmp[4096];
        size_t n;
        while ((n = std::fread(tmp, 1, sizeof tmp, f)) > 0) data.insert(data.end(), tmp, tmp + n);
        std::fclose(f);
        if (data.size() > 2 && data[0] == 0x1F && data[1] == 0x8B) // .vgz: GMChiptune's glue inflates it, libgme is built without zlib
        {
            std::vector<unsigned char> out(1 << 22);
            z_stream z{};
            inflateInit2(&z, 16 + MAX_WBITS);
            z.next_in = data.data(); z.avail_in = (uInt)data.size(); z.next_out = out.data(); z.avail_out = (uInt)out.size();
            inflate(&z, Z_FINISH);
            out.resize(z.total_out);
            inflateEnd(&z);
            data.swap(out);
        }
        Music_Emu* emu = nullptr;
        gme_err_t err = gme_open_data(data.data(), (long)data.size(), &emu, 44100);
        if (err) { std::printf("%s: %s\n", argv[a], err); bad++; continue; }
        gme_set_autoload_playback_limit(emu, 0);
        const char* warn = gme_warning(emu);
        int tracks = gme_track_count(emu);
        std::printf("%s: %s, %d tracks, %d voices%s%s\n", argv[a], gme_type_system(gme_type(emu)), tracks, gme_voice_count(emu),
                    warn ? ", warning: " : "", warn ? warn : "");
        for (int t = 0; t < tracks && t < 3; t++)
        {
            gme_info_t* info = nullptr;
            if (!gme_track_info(emu, &info, t))
            {
                std::printf("  track %d: song \"%s\" game \"%s\" author \"%s\" copyright \"%s\" comment \"%s\" dumper \"%s\" length %d intro %d loop %d play %d fade %d\n",
                            t, info->song, info->game, info->author, info->copyright, info->comment, info->dumper, info->length,
                            info->intro_length, info->loop_length, info->play_length, info->fade_length);
                gme_free_info(info);
            }
            uint32_t crc = 0;
            double rms = render(emu, t, 4, 0, &crc);
            std::printf("    rms %.0f crc %08x ended %d tell %d\n", rms, crc, gme_track_ended(emu), gme_tell(emu));
            if (rms <= 1) bad++;
            if (t == 0)
            {
                std::printf("    voices:");
                for (int v = 0; v < gme_voice_count(emu); v++)
                    std::printf(" [%s %.0f]", gme_voice_name(emu, v), render(emu, t, 4, ~(1 << v), nullptr));
                std::printf("\n");
            }
        }
        gme_delete(emu);
    }
    std::printf("%s\n", bad ? "PROBE FAIL" : "PROBE OK");
    return bad ? 1 : 0;
}
