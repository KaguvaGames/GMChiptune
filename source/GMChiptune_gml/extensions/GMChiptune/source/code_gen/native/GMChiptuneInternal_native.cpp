// ##### extgen :: Auto-generated file do not edit!! #####

#include "GMChiptuneInternal_native.h"
#include "GMChiptuneInternal_exports.h"

using namespace gm_structs;
using namespace gm::wire::codec;

static std::queue<gm::wire::GMBuffer> __buffer_queue;

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMChiptune_queue_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::wire::GMBuffer __buff{__arg_buffer, static_cast<uint64_t>(__arg_buffer_length)};
    __buffer_queue.push(__buff);

    return 1.0;
}

GMEXPORT char* __EXT_NATIVE__chiptune_get_version()
{
    static std::string __result;
    __result = chiptune_get_version();
    return (char*)__result.c_str();
}

GMEXPORT char* __EXT_NATIVE__chiptune_library_version()
{
    static std::string __result;
    __result = chiptune_library_version();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__chiptune_is_ready()
{
    auto&& __result = chiptune_is_ready();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_preferred_rate()
{
    auto&& __result = chiptune_preferred_rate();
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__chiptune_last_error()
{
    static std::string __result;
    __result = chiptune_last_error();
    return (char*)__result.c_str();
}

GMEXPORT char* __EXT_NATIVE__chiptune_extensions()
{
    static std::string __result;
    __result = chiptune_extensions();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__chiptune_shutdown()
{
    chiptune_shutdown();
    return 0;
}

GMEXPORT char* __EXT_NATIVE__chiptune_probe(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: optional<Float64>
    std::optional<double> offset = gm::wire::codec::readOptional<double>(__br);

    // field: size, type: optional<Float64>
    std::optional<double> size = gm::wire::codec::readOptional<double>(__br);

    static std::string __result;
    __result = chiptune_probe(buffer, offset, size);
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__chiptune_load_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: optional<Float64>
    std::optional<double> offset = gm::wire::codec::readOptional<double>(__br);

    // field: size, type: optional<Float64>
    std::optional<double> size = gm::wire::codec::readOptional<double>(__br);

    auto&& __result = chiptune_load_buffer(buffer, offset, size);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_load_playlist(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: music, type: Float64
    double music = gm::wire::codec::readValue<double>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: optional<Float64>
    std::optional<double> offset = gm::wire::codec::readOptional<double>(__br);

    // field: size, type: optional<Float64>
    std::optional<double> size = gm::wire::codec::readOptional<double>(__br);

    auto&& __result = chiptune_load_playlist(music, buffer, offset, size);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_free(double music)
{
    auto&& __result = chiptune_free(static_cast<double>(music));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_exists(double music)
{
    auto&& __result = chiptune_exists(static_cast<double>(music));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_count()
{
    auto&& __result = chiptune_count();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_track_count(double music)
{
    auto&& __result = chiptune_track_count(static_cast<double>(music));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_get_info(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: music, type: Float64
    double music = gm::wire::codec::readValue<double>(__br);

    // field: track, type: optional<Int32>
    std::optional<std::int32_t> track = gm::wire::codec::readOptional<std::int32_t>(__br);

    auto&& __result = chiptune_get_info(music, track);
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct ChiptuneInfo
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT char* __EXT_NATIVE__chiptune_get_warning(double music)
{
    static std::string __result;
    __result = chiptune_get_warning(static_cast<double>(music));
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__chiptune_start_track(double music, double track)
{
    auto&& __result = chiptune_start_track(static_cast<double>(music), static_cast<std::int32_t>(track));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_get_track(double music)
{
    auto&& __result = chiptune_get_track(static_cast<double>(music));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_set_option(double music, double option, double value)
{
    auto&& __result = chiptune_set_option(static_cast<double>(music), static_cast<std::int32_t>(option), static_cast<double>(value));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_get_option(double music, double option)
{
    auto&& __result = chiptune_get_option(static_cast<double>(music), static_cast<std::int32_t>(option));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_set_fade(double music, double start, double seconds)
{
    auto&& __result = chiptune_set_fade(static_cast<double>(music), static_cast<double>(start), static_cast<double>(seconds));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_render(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: music, type: Float64
    double music = gm::wire::codec::readValue<double>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Float64
    double offset = gm::wire::codec::readValue<double>(__br);

    // field: frames, type: Int32
    std::int32_t frames = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = chiptune_render(music, buffer, offset, frames);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_sync(double music, double frames)
{
    auto&& __result = chiptune_sync(static_cast<double>(music), static_cast<double>(frames));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_drop_pending(double music)
{
    auto&& __result = chiptune_drop_pending(static_cast<double>(music));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_get_state(double music, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = chiptune_get_state(static_cast<double>(music));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct ChiptuneState
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__chiptune_is_finished(double music)
{
    auto&& __result = chiptune_is_finished(static_cast<double>(music));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_get_rendered(double music)
{
    auto&& __result = chiptune_get_rendered(static_cast<double>(music));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_seek(double music, double seconds)
{
    auto&& __result = chiptune_seek(static_cast<double>(music), static_cast<double>(seconds));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_voice_count(double music)
{
    auto&& __result = chiptune_voice_count(static_cast<double>(music));
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__chiptune_voice_name(double music, double voice)
{
    static std::string __result;
    __result = chiptune_voice_name(static_cast<double>(music), static_cast<std::int32_t>(voice));
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__chiptune_voice_mute(double music, double voice, double muted)
{
    auto&& __result = chiptune_voice_mute(static_cast<double>(music), static_cast<std::int32_t>(voice), static_cast<bool>(muted));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_voice_is_muted(double music, double voice)
{
    auto&& __result = chiptune_voice_is_muted(static_cast<double>(music), static_cast<std::int32_t>(voice));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_set_mute_mask(double music, double mask)
{
    auto&& __result = chiptune_set_mute_mask(static_cast<double>(music), static_cast<std::int32_t>(mask));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__chiptune_get_mute_mask(double music)
{
    auto&& __result = chiptune_get_mute_mask(static_cast<double>(music));
    return static_cast<double>(__result);
}

