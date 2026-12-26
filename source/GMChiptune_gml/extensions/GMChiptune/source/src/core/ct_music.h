// GMChiptune's engine: one music file on libgme (through ct_gme.h), with no GameMaker in it. tests/core_test.cpp tests it alone.
#pragma once

#include <cstddef>
#include <cstdint>
#include <deque>
#include <string>
#include <vector>

namespace ct
{

enum Option
{
    kTempo = 0,
    kGain = 1,
    kStereoDepth = 2,
    kLoop = 3,
    kFade = 4,
    kTreble = 5,
    kBass = 6,
    kAccuracy = 7,
    kIgnoreSilence = 8,
    kSampleRate = 9,
    kLength = 10,
    kOptions = 11
};

struct Info
{
    std::string system, game, song, author, copyright, comment, dumper;
    double length = -1, intro = -1, loop = -1, play = 0, fade = 0;
    int track = 0, tracks = 0, voices = 0;
};

struct State
{
    int track = 0;
    double seconds = 0, renderedSeconds = 0, rendered = 0, heard = 0;
    bool finished = false, ended = false, fading = false;
};

class Music
{
public:
    Music() = default;
    Music(const Music&) = delete;
    Music& operator=(const Music&) = delete;
    ~Music();

    // false: error() says why. A .vgz is unpacked first
    bool open(const unsigned char* p, std::size_t n, int rate);
    bool loadPlaylist(const unsigned char* p, std::size_t n);
    const std::string& error() const { return error_; }

    int tracks() const;
    int track() const { return track_; }
    bool startTrack(int track);
    Info info(int track) const;
    std::string warning() const;

    // false: the value is out of range (error() says the range)
    bool setOption(int option, double value);
    double option(int option) const;
    // start < 0: no fade, it never ends
    void setFade(double start, double seconds);

    // Stereo frames of 16 bits. Fewer than asked at the end, then 0. -1 when libgme failed
    int render(std::int16_t* out, int frames);
    void sync(double heard);
    void dropPending();
    State state() const;
    bool finished() const { return finished_; }
    double rendered() const { return rendered_; }
    double seek(double seconds);

    int voices() const;
    std::string voiceName(int voice) const;
    void setMask(int mask);
    int mask() const { return mask_; }

private:
    struct Piece
    {
        double frame, frames, from, to; // frames, and seconds of the track at its start and end
    };
    std::string text(int kind, int index) const;
    bool reopen();
    void applyEnd();
    void rebase();
    void heardAt(double frame, double& seconds) const;
    void fail(const std::string& why) { error_ = why; }

    int h_ = 0;
    std::vector<unsigned char> data_, playlist_;
    std::string error_;
    int rate_ = 48000, track_ = 0, mask_ = 0;
    double tempo_ = 1, gain_ = 1, stereo_ = 0, fadeOption_ = -1, length_ = 0;
    bool loop_ = false, accuracy_ = false, ignoreSilence_ = false;
    bool eqChanged_ = false;
    double treble_ = 0, bass_ = 0;
    bool manualFade_ = false;
    double fadeStart_ = -1, fadeLength_ = 0;
    double pos_ = 0, rendered_ = 0, heard_ = 0, heardPos_ = 0;
    double base_ = 0, baseStep_ = 0; // pos_ = base_ + baseFrames_ * the seconds of one frame
    long long baseFrames_ = 0;
    bool synced_ = false, finished_ = false;
    std::deque<Piece> pieces_;
};

std::string libraryVersion();
std::string extensions();
// The type by the first bytes ("nsf", "vgz"...), "" if none
std::string probe(const unsigned char* p, std::size_t n);
bool isGzip(const unsigned char* p, std::size_t n);
bool gunzip(const unsigned char* p, std::size_t n, std::vector<unsigned char>& out, std::string& error);

} // namespace ct
