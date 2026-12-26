// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include "core/GMExtUtils.h"

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMChiptune_queue_buffer(char* __arg_buffer, double __arg_buffer_length);

GMEXPORT char* __EXT_NATIVE__chiptune_get_version();
GMEXPORT char* __EXT_NATIVE__chiptune_library_version();
GMEXPORT double __EXT_NATIVE__chiptune_is_ready();
GMEXPORT double __EXT_NATIVE__chiptune_preferred_rate();
GMEXPORT char* __EXT_NATIVE__chiptune_last_error();
GMEXPORT char* __EXT_NATIVE__chiptune_extensions();
GMEXPORT double __EXT_NATIVE__chiptune_shutdown();
GMEXPORT char* __EXT_NATIVE__chiptune_probe(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__chiptune_load_buffer(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__chiptune_load_playlist(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__chiptune_free(double music);
GMEXPORT double __EXT_NATIVE__chiptune_exists(double music);
GMEXPORT double __EXT_NATIVE__chiptune_count();
GMEXPORT double __EXT_NATIVE__chiptune_track_count(double music);
GMEXPORT double __EXT_NATIVE__chiptune_get_info(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT char* __EXT_NATIVE__chiptune_get_warning(double music);
GMEXPORT double __EXT_NATIVE__chiptune_start_track(double music, double track);
GMEXPORT double __EXT_NATIVE__chiptune_get_track(double music);
GMEXPORT double __EXT_NATIVE__chiptune_set_option(double music, double option, double value);
GMEXPORT double __EXT_NATIVE__chiptune_get_option(double music, double option);
GMEXPORT double __EXT_NATIVE__chiptune_set_fade(double music, double start, double seconds);
GMEXPORT double __EXT_NATIVE__chiptune_render(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__chiptune_sync(double music, double frames);
GMEXPORT double __EXT_NATIVE__chiptune_drop_pending(double music);
GMEXPORT double __EXT_NATIVE__chiptune_get_state(double music, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__chiptune_is_finished(double music);
GMEXPORT double __EXT_NATIVE__chiptune_get_rendered(double music);
GMEXPORT double __EXT_NATIVE__chiptune_seek(double music, double seconds);
GMEXPORT double __EXT_NATIVE__chiptune_voice_count(double music);
GMEXPORT char* __EXT_NATIVE__chiptune_voice_name(double music, double voice);
GMEXPORT double __EXT_NATIVE__chiptune_voice_mute(double music, double voice, double muted);
GMEXPORT double __EXT_NATIVE__chiptune_voice_is_muted(double music, double voice);
GMEXPORT double __EXT_NATIVE__chiptune_set_mute_mask(double music, double mask);
GMEXPORT double __EXT_NATIVE__chiptune_get_mute_mask(double music);

