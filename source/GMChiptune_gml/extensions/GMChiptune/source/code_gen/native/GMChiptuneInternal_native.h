// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
    enum class ChiptuneError : std::int32_t
    {
        Ok = 0,
        NoMusic = -1,
        InvalidArgument = -2,
        Failed = -3
    };

    enum class ChiptuneOption : std::int32_t
    {
        Tempo = 0,
        Gain = 1,
        StereoDepth = 2,
        Loop = 3,
        Fade = 4,
        Treble = 5,
        Bass = 6,
        Accuracy = 7,
        IgnoreSilence = 8,
        SampleRate = 9,
        Length = 10
    };

}


namespace gm_structs
{
    struct ChiptuneInfo;
    struct ChiptuneState;

    struct ChiptuneInfo
    {
        std::string system;
        std::string game;
        std::string song;
        std::string author;
        std::string copyright;
        std::string comment;
        std::string dumper;
        double length;
        double intro_length;
        double loop_length;
        double play_length;
        double fade_length;
        std::int32_t track;
        std::int32_t tracks;
        std::int32_t voices;
    };

    struct ChiptuneState
    {
        std::int32_t track;
        double seconds;
        double rendered_seconds;
        double rendered;
        double heard;
        bool finished;
        bool ended;
        bool fading;
    };

}

namespace gm::wire::codec
{
    template<>
    inline void writeValue<gm_structs::ChiptuneInfo>(gm::byteio::IByteWriter& _buf, const gm_structs::ChiptuneInfo& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.system);
        gm::wire::codec::writeValue(_buf, obj.game);
        gm::wire::codec::writeValue(_buf, obj.song);
        gm::wire::codec::writeValue(_buf, obj.author);
        gm::wire::codec::writeValue(_buf, obj.copyright);
        gm::wire::codec::writeValue(_buf, obj.comment);
        gm::wire::codec::writeValue(_buf, obj.dumper);
        gm::wire::codec::writeValue(_buf, obj.length);
        gm::wire::codec::writeValue(_buf, obj.intro_length);
        gm::wire::codec::writeValue(_buf, obj.loop_length);
        gm::wire::codec::writeValue(_buf, obj.play_length);
        gm::wire::codec::writeValue(_buf, obj.fade_length);
        gm::wire::codec::writeValue(_buf, obj.track);
        gm::wire::codec::writeValue(_buf, obj.tracks);
        gm::wire::codec::writeValue(_buf, obj.voices);
    }

    template<>
    inline gm_structs::ChiptuneInfo readValue<gm_structs::ChiptuneInfo>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ChiptuneInfo obj;
        obj.system = gm::wire::codec::readValue<std::string>(_buf);
        obj.game = gm::wire::codec::readValue<std::string>(_buf);
        obj.song = gm::wire::codec::readValue<std::string>(_buf);
        obj.author = gm::wire::codec::readValue<std::string>(_buf);
        obj.copyright = gm::wire::codec::readValue<std::string>(_buf);
        obj.comment = gm::wire::codec::readValue<std::string>(_buf);
        obj.dumper = gm::wire::codec::readValue<std::string>(_buf);
        obj.length = gm::wire::codec::readValue<double>(_buf);
        obj.intro_length = gm::wire::codec::readValue<double>(_buf);
        obj.loop_length = gm::wire::codec::readValue<double>(_buf);
        obj.play_length = gm::wire::codec::readValue<double>(_buf);
        obj.fade_length = gm::wire::codec::readValue<double>(_buf);
        obj.track = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.tracks = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.voices = gm::wire::codec::readValue<std::int32_t>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ChiptuneState>(gm::byteio::IByteWriter& _buf, const gm_structs::ChiptuneState& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.track);
        gm::wire::codec::writeValue(_buf, obj.seconds);
        gm::wire::codec::writeValue(_buf, obj.rendered_seconds);
        gm::wire::codec::writeValue(_buf, obj.rendered);
        gm::wire::codec::writeValue(_buf, obj.heard);
        gm::wire::codec::writeValue(_buf, obj.finished);
        gm::wire::codec::writeValue(_buf, obj.ended);
        gm::wire::codec::writeValue(_buf, obj.fading);
    }

    template<>
    inline gm_structs::ChiptuneState readValue<gm_structs::ChiptuneState>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ChiptuneState obj;
        obj.track = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.seconds = gm::wire::codec::readValue<double>(_buf);
        obj.rendered_seconds = gm::wire::codec::readValue<double>(_buf);
        obj.rendered = gm::wire::codec::readValue<double>(_buf);
        obj.heard = gm::wire::codec::readValue<double>(_buf);
        obj.finished = gm::wire::codec::readValue<bool>(_buf);
        obj.ended = gm::wire::codec::readValue<bool>(_buf);
        obj.fading = gm::wire::codec::readValue<bool>(_buf);
        return obj;
    }

}

namespace gm::wire::details
{
    template<>
    struct gm_struct_traits<gm_structs::ChiptuneInfo>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 0;
    };

    template<>
    struct gm_struct_traits<gm_structs::ChiptuneState>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 1;
    };

}

std::string chiptune_get_version();
std::string chiptune_library_version();
bool chiptune_is_ready();
std::int32_t chiptune_preferred_rate();
std::string chiptune_last_error();
std::string chiptune_extensions();
void chiptune_shutdown();
std::string chiptune_probe(gm::wire::GMBuffer buffer, std::optional<double> offset, std::optional<double> size);
double chiptune_load_buffer(gm::wire::GMBuffer buffer, std::optional<double> offset, std::optional<double> size);
std::int32_t chiptune_load_playlist(double music, gm::wire::GMBuffer buffer, std::optional<double> offset, std::optional<double> size);
bool chiptune_free(double music);
bool chiptune_exists(double music);
std::int32_t chiptune_count();
std::int32_t chiptune_track_count(double music);
gm_structs::ChiptuneInfo chiptune_get_info(double music, std::optional<std::int32_t> track);
std::string chiptune_get_warning(double music);
std::int32_t chiptune_start_track(double music, std::int32_t track);
std::int32_t chiptune_get_track(double music);
std::int32_t chiptune_set_option(double music, std::int32_t option, double value);
double chiptune_get_option(double music, std::int32_t option);
std::int32_t chiptune_set_fade(double music, double start, double seconds);
std::int32_t chiptune_render(double music, gm::wire::GMBuffer buffer, double offset, std::int32_t frames);
std::int32_t chiptune_sync(double music, double frames);
std::int32_t chiptune_drop_pending(double music);
gm_structs::ChiptuneState chiptune_get_state(double music);
bool chiptune_is_finished(double music);
double chiptune_get_rendered(double music);
double chiptune_seek(double music, double seconds);
std::int32_t chiptune_voice_count(double music);
std::string chiptune_voice_name(double music, std::int32_t voice);
std::int32_t chiptune_voice_mute(double music, std::int32_t voice, bool muted);
bool chiptune_voice_is_muted(double music, std::int32_t voice);
std::int32_t chiptune_set_mute_mask(double music, std::int32_t mask);
std::int32_t chiptune_get_mute_mask(double music);
