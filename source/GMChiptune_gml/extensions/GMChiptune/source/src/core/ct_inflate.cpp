// GMChiptune: unpacks .vgz (gzip). libgme is built without zlib on every platform, so this small inflater (RFC 1951/1952) does it.
// Every read and write is checked: a broken file gives an error, never a crash.
#include "ct_music.h"

#include <algorithm>
#include <cstdint>
#include <cstring>

namespace ct
{
namespace
{
struct Huffman
{
    std::uint16_t count[16];
    std::uint16_t symbol[320];
};

struct Reader
{
    const unsigned char* p;
    std::size_t n, at = 0;
    std::uint32_t hold = 0;
    int have = 0;
    bool bad = false;

    int bits(int k)
    {
        while (have < k)
        {
            if (at >= n)
            {
                bad = true;
                return 0;
            }
            hold |= static_cast<std::uint32_t>(p[at++]) << have;
            have += 8;
        }
        const int v = static_cast<int>(hold & ((1u << k) - 1));
        hold >>= k;
        have -= k;
        return v;
    }
};

bool build(Huffman& h, const unsigned char* lengths, int n)
{
    std::uint16_t offs[16];
    std::memset(h.count, 0, sizeof h.count);
    std::memset(h.symbol, 0, sizeof h.symbol);
    for (int i = 0; i < n; i++)
        h.count[lengths[i]]++;
    h.count[0] = 0;
    offs[1] = 0;
    for (int i = 1; i < 15; i++)
        offs[i + 1] = static_cast<std::uint16_t>(offs[i] + h.count[i]);
    for (int i = 0; i < n; i++)
        if (lengths[i])
            h.symbol[offs[lengths[i]]++] = static_cast<std::uint16_t>(i);
    return true;
}

int decode(Reader& r, const Huffman& h)
{
    int code = 0, first = 0, index = 0;
    for (int len = 1; len < 16; len++)
    {
        code |= r.bits(1);
        if (r.bad)
            return -1;
        const int c = h.count[len];
        if (code - c < first)
            return h.symbol[index + (code - first)];
        index += c;
        first = (first + c) << 1;
        code <<= 1;
    }
    return -1;
}

const std::uint16_t kLenBase[29] = {3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258};
const std::uint8_t kLenBits[29] = {0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0};
const std::uint16_t kDistBase[30] = {1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577};
const std::uint8_t kDistBits[30] = {0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13};
const unsigned char kOrder[19] = {16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15};

bool block(Reader& r, const Huffman& lit, const Huffman& dist, std::vector<unsigned char>& out, std::size_t most)
{
    for (;;)
    {
        const int s = decode(r, lit);
        if (s < 0)
            return false;
        if (s < 256)
        {
            if (out.size() >= most)
                return false;
            out.push_back(static_cast<unsigned char>(s));
            continue;
        }
        if (s == 256)
            return true;
        if (s > 285)
            return false;
        const std::size_t len = kLenBase[s - 257] + static_cast<std::size_t>(r.bits(kLenBits[s - 257]));
        const int d = decode(r, dist);
        if (d < 0 || d > 29 || r.bad)
            return false;
        const std::size_t back = kDistBase[d] + static_cast<std::size_t>(r.bits(kDistBits[d]));
        if (r.bad || back > out.size() || out.size() + len > most)
            return false;
        const std::size_t from = out.size() - back;
        for (std::size_t i = 0; i < len; i++)
            out.push_back(out[from + i]);
    }
}
} // namespace

bool isGzip(const unsigned char* p, std::size_t n) { return n >= 18 && p[0] == 0x1F && p[1] == 0x8B && p[2] == 8; }

bool gunzip(const unsigned char* p, std::size_t n, std::vector<unsigned char>& out, std::string& error)
{
    error = "the .vgz file is broken";
    if (!isGzip(p, n))
        return false;
    const int flags = p[3];
    std::size_t at = 10;
    if (flags & 4)
    {
        if (at + 2 > n)
            return false;
        at += 2 + (p[at] | p[at + 1] << 8);
    }
    for (int f : {8, 16})
        if (flags & f)
        {
            while (at < n && p[at])
                at++;
            at++;
        }
    if (flags & 2)
        at += 2;
    if (at + 8 > n)
        return false;
    const std::size_t size = static_cast<std::size_t>(p[n - 4]) | static_cast<std::size_t>(p[n - 3]) << 8 |
                             static_cast<std::size_t>(p[n - 2]) << 16 | static_cast<std::size_t>(p[n - 1]) << 24;
    const std::size_t most = 64u << 20; // a VGM is never that large
    // The size at the end is only trusted once the whole stream has unpacked to it: in a cut file it is any 4 bytes.
    out.clear();
    out.reserve(std::min(size, std::min(most, n * 16 + 4096)));
    Reader r{p + at, n - 8 - at};
    Huffman lit, dist;
    int last;
    do
    {
        last = r.bits(1);
        const int type = r.bits(2);
        if (r.bad)
            return false;
        if (type == 0)
        {
            r.hold = 0;
            r.have = 0;
            if (r.at + 4 > r.n)
                return false;
            const std::size_t len = r.p[r.at] | r.p[r.at + 1] << 8;
            r.at += 4;
            if (r.at + len > r.n || out.size() + len > most)
                return false;
            out.insert(out.end(), r.p + r.at, r.p + r.at + len);
            r.at += len;
            continue;
        }
        unsigned char lengths[320];
        if (type == 1)
        {
            std::memset(lengths, 8, 144);
            std::memset(lengths + 144, 9, 112);
            std::memset(lengths + 256, 7, 24);
            std::memset(lengths + 280, 8, 8);
            build(lit, lengths, 288);
            std::memset(lengths, 5, 30);
            build(dist, lengths, 30);
        }
        else if (type == 2)
        {
            const int nl = r.bits(5) + 257, nd = r.bits(5) + 1, nc = r.bits(4) + 4;
            if (r.bad || nl > 286 || nd > 30)
                return false;
            unsigned char cl[19] = {};
            for (int i = 0; i < nc; i++)
                cl[kOrder[i]] = static_cast<unsigned char>(r.bits(3));
            Huffman ct;
            build(ct, cl, 19);
            for (int i = 0; i < nl + nd;)
            {
                const int s = decode(r, ct);
                if (s < 0)
                    return false;
                if (s < 16)
                {
                    lengths[i++] = static_cast<unsigned char>(s);
                    continue;
                }
                if (s == 16 && i == 0)
                    return false;
                const unsigned char v = s == 16 ? lengths[i - 1] : 0;
                int rep = s == 16 ? 3 + r.bits(2) : s == 17 ? 3 + r.bits(3) : 11 + r.bits(7);
                if (r.bad || i + rep > nl + nd)
                    return false;
                while (rep--)
                    lengths[i++] = v;
            }
            build(lit, lengths, nl);
            build(dist, lengths + nl, nd);
        }
        else
            return false;
        if (!block(r, lit, dist, out, most))
        {
            if (out.size() + 258 >= most)
                error = "the .vgz file unpacks to more than 64 MB";
            return false;
        }
    } while (!last);
    if (out.size() >= most)
        error = "the .vgz file unpacks to more than 64 MB";
    if (out.size() != size)
        return false;
    error.clear();
    return true;
}

} // namespace ct
