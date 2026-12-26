// How long the engine takes to work out music, and 60-second WAV files of it (to compare sizes with OGG).
//   bench <test music folder> <output folder>
// Per file: renders 60 s at 48000 Hz (Loop on), 7 times; prints the median time for one second of music.
#include "ct_music.h"
#include <algorithm>
#include <chrono>
#include <cstdio>
#include <fstream>
#include <iterator>
#include <string>
#include <vector>

static void wav(const std::string& path, const std::vector<std::int16_t>& s, int rate)
{
    std::ofstream f(path, std::ios::binary);
    auto u32 = [&](unsigned v) { f.write(reinterpret_cast<const char*>(&v), 4); };
    auto u16 = [&](unsigned short v) { f.write(reinterpret_cast<const char*>(&v), 2); };
    unsigned bytes = unsigned(s.size() * 2);
    f.write("RIFF", 4); u32(36 + bytes); f.write("WAVEfmt ", 8); u32(16); u16(1); u16(2); u32(rate); u32(rate * 4); u16(4); u16(16);
    f.write("data", 4); u32(bytes); f.write(reinterpret_cast<const char*>(s.data()), bytes);
}

int main(int argc, char** argv)
{
    if (argc < 3) return 2;
    const std::string dir = argv[1], out = argv[2];
    const int rate = 48000, seconds = 60;
    for (const char* name : {"ct_theme.nsf", "ct_theme.spc", "ct_theme.gbs", "ct_theme.vgm", "ct_theme.hes"})
    {
        std::ifstream f(dir + "/" + name, std::ios::binary);
        std::vector<unsigned char> data((std::istreambuf_iterator<char>(f)), {});
        std::vector<double> times;
        std::vector<std::int16_t> all;
        for (int run = 0; run < 7; run++)
        {
            ct::Music m;
            if (!m.open(data.data(), data.size(), rate)) { std::printf("%s: %s\n", name, m.error().c_str()); return 1; }
            m.setOption(ct::kLoop, 1);
            m.startTrack(0);
            std::vector<std::int16_t> buf(rate * seconds * 2);
            auto t0 = std::chrono::steady_clock::now();
            int done = 0;
            while (done < rate * seconds)
            {
                int n = m.render(buf.data() + done * 2, std::min(1024, rate * seconds - done));
                if (n <= 0) break;
                done += n;
            }
            times.push_back(std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count() / seconds);
            if (run == 0) { buf.resize(done * 2); all = buf; }
        }
        std::sort(times.begin(), times.end());
        std::printf("%s bytes=%zu ms_per_second=%.3f min=%.3f max=%.3f\n", name, data.size(), times[3], times[0], times[6]);
        wav(out + "/" + name + ".wav", all, rate);
    }
}
