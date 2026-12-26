// GMChiptune on HTML5: what the C++ asks of tools/web/bridge.js. Nothing on the other platforms.
#pragma once

#include <cstddef>
#include <cstdint>

#if defined(__EMSCRIPTEN__)

// The game's buffers live outside WebAssembly's memory: the bridge copies just the bytes named here
extern "C" void gmct_reading(const void* p, std::uint32_t bytes);
extern "C" void gmct_written(const void* p, std::uint32_t bytes);
extern "C" int gmct_rate();
inline int webRate() { return gmct_rate(); }
inline void webReading(const void* p, std::size_t n)
{
    if (n)
        gmct_reading(p, static_cast<std::uint32_t>(n));
}
inline void webWritten(const void* p, std::size_t n)
{
    if (n)
        gmct_written(p, static_cast<std::uint32_t>(n));
}

#else

inline int webRate() { return 48000; }
inline void webReading(const void*, std::size_t) {}
inline void webWritten(const void*, std::size_t) {}

#endif
