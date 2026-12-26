// ##### extgen :: Auto-generated file do not edit!! #####

#import <Foundation/Foundation.h>

@interface GMChiptuneInternal : NSObject
- (char*)__EXT_NATIVE__chiptune_get_version;
- (char*)__EXT_NATIVE__chiptune_library_version;
- (double)__EXT_NATIVE__chiptune_is_ready;
- (double)__EXT_NATIVE__chiptune_preferred_rate;
- (char*)__EXT_NATIVE__chiptune_last_error;
- (char*)__EXT_NATIVE__chiptune_extensions;
- (double)__EXT_NATIVE__chiptune_shutdown;
- (char*)__EXT_NATIVE__chiptune_probe:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__chiptune_load_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__chiptune_load_playlist:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__chiptune_free:(double)music;
- (double)__EXT_NATIVE__chiptune_exists:(double)music;
- (double)__EXT_NATIVE__chiptune_count;
- (double)__EXT_NATIVE__chiptune_track_count:(double)music;
- (double)__EXT_NATIVE__chiptune_get_info:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length;
- (char*)__EXT_NATIVE__chiptune_get_warning:(double)music;
- (double)__EXT_NATIVE__chiptune_start_track:(double)music arg1:(double)track;
- (double)__EXT_NATIVE__chiptune_get_track:(double)music;
- (double)__EXT_NATIVE__chiptune_set_option:(double)music arg1:(double)option arg2:(double)value;
- (double)__EXT_NATIVE__chiptune_get_option:(double)music arg1:(double)option;
- (double)__EXT_NATIVE__chiptune_set_fade:(double)music arg1:(double)start arg2:(double)seconds;
- (double)__EXT_NATIVE__chiptune_render:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__chiptune_sync:(double)music arg1:(double)frames;
- (double)__EXT_NATIVE__chiptune_drop_pending:(double)music;
- (double)__EXT_NATIVE__chiptune_get_state:(double)music arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__chiptune_is_finished:(double)music;
- (double)__EXT_NATIVE__chiptune_get_rendered:(double)music;
- (double)__EXT_NATIVE__chiptune_seek:(double)music arg1:(double)seconds;
- (double)__EXT_NATIVE__chiptune_voice_count:(double)music;
- (char*)__EXT_NATIVE__chiptune_voice_name:(double)music arg1:(double)voice;
- (double)__EXT_NATIVE__chiptune_voice_mute:(double)music arg1:(double)voice arg2:(double)muted;
- (double)__EXT_NATIVE__chiptune_voice_is_muted:(double)music arg1:(double)voice;
- (double)__EXT_NATIVE__chiptune_set_mute_mask:(double)music arg1:(double)mask;
- (double)__EXT_NATIVE__chiptune_get_mute_mask:(double)music;
- (double)__EXT_NATIVE__GMChiptune_queue_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
@end

