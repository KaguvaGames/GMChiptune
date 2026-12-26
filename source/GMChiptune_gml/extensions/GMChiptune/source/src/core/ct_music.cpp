// GMChiptune's engine. See ct_music.h.
//
// - The fade at the end is ours, not libgme's (libgme's own is switched off): it is counted in seconds of the track, so it
//   stays right when the tempo changes, and the track ends exactly where the fade ends.
// - Mutes: libgme works out a little sound ahead when a track starts or seeks, and the YM2612 of .vgm/.gym forgets its mutes
//   there. With voices muted, a start or seek therefore runs with "ignore silence" on (nothing worked out ahead) and the mutes
//   are set again after it. The price: with voices muted, a track that begins silent is not skipped to its first sound.
// - The same sound everywhere: 16 bits from libgme; gain and fade in double without fused multiply-add, rounded the same way.
#include "ct_music.h"

#include "ct_gme.h"

#include <algorithm>
#include <cmath>
#include <cstring>

namespace ct
{

namespace
{
const double kDefaultFade = 8;
const int kBlock = 1024; // frames libgme renders at once

// libgme 0.6.6 accepts an .nsfe without a DATA chunk (or with its tag damaged) and then plays an emulator that was never set
// up: it crashes or hangs. Such a file is refused here, so libgme stays as it is. Real files: "NSFE", then chunks of
// size (4 bytes, little-endian) + tag (4 bytes) + data, with INFO first, DATA after it and NEND at the end.
bool nsfeComplete(const std::vector<unsigned char>& d)
{
    if (d.size() < 4 || std::memcmp(d.data(), "NSFE", 4) != 0)
        return true; // not an .nsfe: nothing to check
    std::size_t at = 4;
    bool info = false, data = false;
    while (at + 8 <= d.size())
    {
        const std::size_t size = static_cast<std::size_t>(d[at]) | static_cast<std::size_t>(d[at + 1]) << 8 |
                                 static_cast<std::size_t>(d[at + 2]) << 16 | static_cast<std::size_t>(d[at + 3]) << 24;
        const unsigned char* tag = &d[at + 4];
        at += 8;
        if (size > d.size() - at)
            return false;
        if (std::memcmp(tag, "INFO", 4) == 0)
            info = size >= 8;
        else if (std::memcmp(tag, "DATA", 4) == 0)
            data = info && size > 0;
        else if (std::memcmp(tag, "NEND", 4) == 0)
            return info && data;
        at += size;
    }
    return info && data;
}

std::string lower(std::string s)
{
    for (char& c : s)
        if (c >= 'A' && c <= 'Z')
            c = static_cast<char>(c + 32);
    return s;
}
std::string ctbText(int kind, int h, int index)
{
    char buf[4096];
    const int n = ctb_text(kind, h, index, buf, sizeof buf);
    return std::string(buf, static_cast<std::size_t>(std::max(0, n)));
}
} // namespace

std::string libraryVersion() { return ctbText(kCtbVersion, 0, 0); }
std::string extensions() { return ctbText(kCtbExtensions, 0, 0); }

std::string probe(const unsigned char* p, std::size_t n)
{
    if (isGzip(p, n))
        return "vgz";
    if (n < 4)
        return "";
    char buf[16];
    const int k = ctb_identify(p, buf, sizeof buf);
    return lower(std::string(buf, static_cast<std::size_t>(std::max(0, k))));
}

Music::~Music()
{
    if (h_)
        ctb_delete(h_);
}

std::string Music::text(int kind, int index) const { return ctbText(kind, h_, index); }

bool Music::open(const unsigned char* p, std::size_t n, int rate)
{
    if (isGzip(p, n))
    {
        if (!gunzip(p, n, data_, error_))
            return false;
    }
    else
        data_.assign(p, p + n);
    if (data_.size() > 0x7FFFFFF0u)
    {
        fail("the file is too large");
        return false;
    }
    if (!nsfeComplete(data_))
    {
        fail("the .nsfe file is broken (no music data)");
        return false;
    }
    rate_ = rate;
    return reopen();
}

bool Music::reopen()
{
    if (h_)
        ctb_delete(h_);
    h_ = ctb_open(data_.data(), static_cast<int>(data_.size()), rate_);
    if (!h_)
    {
        fail(ctbText(kCtbError, 0, 0));
        return false;
    }
    ctb_autoload(h_, 0);
    if (!playlist_.empty() && ctb_load_m3u(h_, playlist_.data(), static_cast<int>(playlist_.size())))
        playlist_.clear();
    double eq[2];
    ctb_get_eq(h_, eq);
    if (eqChanged_)
        ctb_set_eq(h_, treble_, bass_);
    else
    {
        treble_ = eq[0];
        bass_ = eq[1];
    }
    ctb_set_tempo(h_, tempo_);
    ctb_set_stereo(h_, stereo_);
    ctb_accuracy(h_, accuracy_ ? 1 : 0);
    ctb_ignore_silence(h_, ignoreSilence_ ? 1 : 0);
    return startTrack(std::min(track_, std::max(0, tracks() - 1)));
}

bool Music::loadPlaylist(const unsigned char* p, std::size_t n)
{
    if (ctb_load_m3u(h_, p, static_cast<int>(n)))
    {
        fail(text(kCtbError, 0));
        return false;
    }
    playlist_.assign(p, p + n);
    return startTrack(0);
}

int Music::tracks() const { return ctb_track_count(h_); }
int Music::voices() const { return ctb_voice_count(h_); }
std::string Music::voiceName(int voice) const { return text(kCtbVoice, voice); }
std::string Music::warning() const { return text(kCtbWarning, 0); }

bool Music::startTrack(int track)
{
    ctb_mute(h_, mask_);
    if (mask_)
        ctb_ignore_silence(h_, 1);
    const bool bad = ctb_start(h_, track) != 0;
    ctb_mute(h_, mask_);
    ctb_ignore_silence(h_, ignoreSilence_ ? 1 : 0);
    ctb_set_fade(h_, -1, 0);
    if (bad)
    {
        fail(text(kCtbError, 0));
        finished_ = true;
        return false;
    }
    track_ = track;
    pos_ = 0;
    rebase();
    finished_ = ctb_ended(h_) != 0;
    manualFade_ = false;
    applyEnd();
    return true;
}

Info Music::info(int track) const
{
    Info r;
    r.track = track;
    r.tracks = tracks();
    r.voices = voices();
    r.system = text(kCtbSystem, 0);
    int t[5] = {-1, -1, -1, 150000, -1};
    if (!ctb_info(h_, track, t))
    {
        r.song = text(kCtbSong, track);
        r.game = text(kCtbGame, track);
        r.author = text(kCtbAuthor, track);
        r.copyright = text(kCtbCopyright, track);
        r.comment = text(kCtbComment, track);
        r.dumper = text(kCtbDumper, track);
    }
    auto sec = [](int ms) { return ms < 0 ? -1.0 : ms / 1000.0; };
    r.length = sec(t[0]);
    r.intro = sec(t[1]);
    r.loop = sec(t[2]);
    r.play = length_ > 0 ? length_ : t[3] > 0 ? t[3] / 1000.0 : 150;
    r.fade = fadeOption_ >= 0 ? fadeOption_ : t[4] >= 0 ? t[4] / 1000.0 : kDefaultFade;
    return r;
}

void Music::applyEnd()
{
    if (manualFade_)
        return;
    if (loop_)
    {
        fadeStart_ = -1;
        fadeLength_ = 0;
        return;
    }
    const Info i = info(track_);
    fadeStart_ = i.play;
    fadeLength_ = i.fade;
}

void Music::setFade(double start, double seconds)
{
    manualFade_ = true;
    fadeStart_ = start < 0 ? -1 : start;
    fadeLength_ = start < 0 ? 0 : std::max(0.0, seconds);
    if (fadeStart_ >= 0 && pos_ >= fadeStart_ + fadeLength_)
        finished_ = true;
}

bool Music::setOption(int option, double v)
{
    auto range = [&](double lo, double hi, const char* why) {
        if (std::isfinite(v) && v >= lo && v <= hi)
            return true;
        fail(why);
        return false;
    };
    switch (option)
    {
    case kTempo:
        if (!range(0.25, 4, "Tempo goes from 0.25 to 4"))
            return false;
        tempo_ = v;
        ctb_set_tempo(h_, v);
        return true;
    case kGain:
        if (!range(0, 4, "Gain goes from 0 to 4"))
            return false;
        gain_ = v;
        return true;
    case kStereoDepth:
        if (!range(0, 1, "StereoDepth goes from 0 to 1"))
            return false;
        stereo_ = v;
        ctb_set_stereo(h_, v);
        return true;
    case kLoop:
        if (!range(0, 1, "Loop is 0 or 1"))
            return false;
        loop_ = v >= 0.5;
        manualFade_ = false;
        applyEnd();
        return true;
    case kFade:
        if (!range(-1, 3600, "Fade goes from 0 to 3600 seconds (-1 = what the file says)"))
            return false;
        fadeOption_ = v < 0 ? -1 : v;
        manualFade_ = false;
        applyEnd();
        return true;
    case kLength:
        if (!range(0, 86400, "Length goes from 0 (what the file says) to 86400 seconds"))
            return false;
        length_ = v;
        manualFade_ = false;
        applyEnd();
        return true;
    case kTreble:
        if (!range(-50, 5, "Treble goes from -50 to 5 decibels"))
            return false;
        treble_ = v;
        eqChanged_ = true;
        ctb_set_eq(h_, treble_, bass_);
        return true;
    case kBass:
        if (!range(1, 16000, "Bass goes from 1 to 16000 Hz"))
            return false;
        bass_ = v;
        eqChanged_ = true;
        ctb_set_eq(h_, treble_, bass_);
        return true;
    case kAccuracy:
        if (!range(0, 1, "Accuracy is 0 or 1"))
            return false;
        accuracy_ = v >= 0.5;
        ctb_accuracy(h_, accuracy_ ? 1 : 0);
        return true;
    case kIgnoreSilence:
        if (!range(0, 1, "IgnoreSilence is 0 or 1"))
            return false;
        ignoreSilence_ = v >= 0.5;
        ctb_ignore_silence(h_, ignoreSilence_ ? 1 : 0);
        return true;
    case kSampleRate:
    {
        if (!range(8000, 96000, "SampleRate goes from 8000 to 96000"))
            return false;
        const int rate = static_cast<int>(v);
        if (rate == rate_)
            return true;
        const int old = rate_;
        rate_ = rate;
        if (reopen())
            return true;
        const std::string why = error_;
        rate_ = old;
        reopen();
        fail(why);
        return false;
    }
    default:
        fail("no such option: a ChiptuneOption");
        return false;
    }
}

double Music::option(int option) const
{
    switch (option)
    {
    case kTempo: return tempo_;
    case kGain: return gain_;
    case kStereoDepth: return stereo_;
    case kLoop: return loop_ ? 1 : 0;
    case kFade: return fadeOption_ >= 0 ? fadeOption_ : info(track_).fade;
    case kLength: return length_;
    case kTreble: return treble_;
    case kBass: return bass_;
    case kAccuracy: return accuracy_ ? 1 : 0;
    case kIgnoreSilence: return ignoreSilence_ ? 1 : 0;
    case kSampleRate: return rate_;
    default: return 0;
    }
}

int Music::render(std::int16_t* out, int frames)
{
    int done = 0;
    while (done < frames && !finished_)
    {
        int n = std::min(frames - done, kBlock);
        const double step = tempo_ / rate_; // seconds of the track a frame
        if (fadeStart_ >= 0)
        {
            const double left = std::ceil((fadeStart_ + fadeLength_ - pos_) / step - 1e-9);
            if (left <= 0)
            {
                finished_ = true;
                break;
            }
            n = static_cast<int>(std::min<double>(n, left));
        }
        std::int16_t* o = out + 2 * done;
        if (ctb_play(h_, o, 2 * n))
        {
            fail(text(kCtbError, 0));
            finished_ = true;
            return done ? done : -1;
        }
        const double from = pos_;
        const bool fading = fadeStart_ >= 0 && from + n * step > fadeStart_;
        if (gain_ != 1 || fading)
            for (int i = 0; i < n; i++)
            {
                double g = gain_;
                if (fading && fadeLength_ > 0)
                {
                    const double x = std::min(1.0, std::max(0.0, (from + i * step - fadeStart_) / fadeLength_));
                    g = g * ((1 - x) * (1 - x));
                }
                else if (fading)
                    g = from + i * step >= fadeStart_ ? 0 : g;
                for (int c = 0; c < 2; c++)
                {
                    const double v = std::floor(o[2 * i + c] * g + 0.5);
                    o[2 * i + c] = static_cast<std::int16_t>(std::max(-32768.0, std::min(32767.0, v)));
                }
            }
        // the position counts whole frames from the last start, seek or tempo change: no drift, the end lands on its frame
        if (step != baseStep_)
        {
            base_ = from;
            baseFrames_ = 0;
            baseStep_ = step;
        }
        baseFrames_ += n;
        pos_ = base_ + static_cast<double>(baseFrames_) * step;
        pieces_.push_back({rendered_, static_cast<double>(n), from, pos_});
        while (pieces_.size() > 4096) // nobody syncs: keep the latest
            pieces_.pop_front();
        rendered_ += n;
        done += n;
        if (ctb_ended(h_))
            finished_ = true;
    }
    if (!synced_)
    {
        heard_ = rendered_;
        heardPos_ = pos_;
    }
    return done;
}

void Music::heardAt(double frame, double& seconds) const
{
    for (const Piece& p : pieces_)
        if (frame < p.frame + p.frames)
        {
            seconds = frame <= p.frame ? p.from : p.from + (frame - p.frame) / p.frames * (p.to - p.from);
            return;
        }
    seconds = pos_;
}

void Music::sync(double heard)
{
    // until the first sync, heard followed rendered: the first one may set it back
    const double at = std::max(0.0, std::min(heard, rendered_));
    heard_ = synced_ ? std::max(heard_, at) : at;
    synced_ = true;
    while (!pieces_.empty() && pieces_.front().frame + pieces_.front().frames <= heard_)
        pieces_.pop_front();
    heardAt(heard_, heardPos_);
}

void Music::dropPending()
{
    pieces_.clear();
    heard_ = rendered_;
    heardPos_ = pos_;
}

State Music::state() const
{
    State s;
    s.track = track_;
    s.seconds = heardPos_;
    s.renderedSeconds = pos_;
    s.rendered = rendered_;
    s.heard = heard_;
    s.finished = finished_;
    s.ended = finished_ && heard_ >= rendered_;
    s.fading = fadeStart_ >= 0 && heardPos_ >= fadeStart_;
    return s;
}

// libgme seeks forward by skipping from where it is and backward by starting again, and its quick skip leaves the filters a
// little different: the same time would sound different by the way it was reached. So every seek starts the track again and
// skips from its start: a seek to a time always gives the same sound.
double Music::seek(double seconds)
{
    ctb_mute(h_, mask_);
    if (mask_)
        ctb_ignore_silence(h_, 1);
    const int ms = static_cast<int>(std::min(86400000.0, std::max(0.0, seconds * 1000)));
    bool bad = ctb_start(h_, track_) != 0;
    if (!bad && mask_)
        ctb_mute(h_, mask_);
    if (!bad && ms > 0)
        bad = ctb_seek_scaled(h_, ms) != 0;
    ctb_mute(h_, mask_);
    ctb_ignore_silence(h_, ignoreSilence_ ? 1 : 0);
    ctb_set_fade(h_, -1, 0);
    if (bad)
        fail(text(kCtbError, 0));
    pos_ = ctb_tell_scaled(h_) / 1000.0;
    rebase();
    finished_ = ctb_ended(h_) != 0 || (fadeStart_ >= 0 && pos_ >= fadeStart_ + fadeLength_);
    return pos_;
}

void Music::rebase()
{
    base_ = pos_;
    baseFrames_ = 0;
    baseStep_ = 0;
}

void Music::setMask(int mask)
{
    mask_ = mask;
    ctb_mute(h_, mask);
}

} // namespace ct
