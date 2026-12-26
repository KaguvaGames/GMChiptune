/**
 * @function_partial chiptune_get_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial chiptune_library_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial chiptune_is_ready
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial chiptune_preferred_rate
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_last_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial chiptune_extensions
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial chiptune_shutdown
 * @function_end
 */

/**
 * @function_partial chiptune_probe
 * @param {Buffer} buffer
 * @param {Real} [offset]
 * @param {Real} [size]
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial chiptune_load_buffer
 * @param {Buffer} buffer
 * @param {Real} [offset]
 * @param {Real} [size]
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_load_playlist
 * @param {Real} music
 * @param {Buffer} buffer
 * @param {Real} [offset]
 * @param {Real} [size]
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_free
 * @param {Real} music
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial chiptune_exists
 * @param {Real} music
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial chiptune_count
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_track_count
 * @param {Real} music
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_get_info
 * @param {Real} music
 * @param {Real} [track]
 * @returns {Struct.ChiptuneInfo}
 * @function_end
 */

/**
 * @function_partial chiptune_get_warning
 * @param {Real} music
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial chiptune_start_track
 * @param {Real} music
 * @param {Real} track
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_get_track
 * @param {Real} music
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_set_option
 * @param {Real} music
 * @param {Real} option
 * @param {Real} value
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_get_option
 * @param {Real} music
 * @param {Real} option
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_set_fade
 * @param {Real} music
 * @param {Real} start
 * @param {Real} seconds
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_render
 * @param {Real} music
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} frames
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_sync
 * @param {Real} music
 * @param {Real} frames
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_drop_pending
 * @param {Real} music
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_get_state
 * @param {Real} music
 * @returns {Struct.ChiptuneState}
 * @function_end
 */

/**
 * @function_partial chiptune_is_finished
 * @param {Real} music
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial chiptune_get_rendered
 * @param {Real} music
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_seek
 * @param {Real} music
 * @param {Real} seconds
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_voice_count
 * @param {Real} music
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_voice_name
 * @param {Real} music
 * @param {Real} voice
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial chiptune_voice_mute
 * @param {Real} music
 * @param {Real} voice
 * @param {Bool} muted
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_voice_is_muted
 * @param {Real} music
 * @param {Real} voice
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial chiptune_set_mute_mask
 * @param {Real} music
 * @param {Real} mask
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial chiptune_get_mute_mask
 * @param {Real} music
 * @returns {Real}
 * @function_end
 */

/**
 * @struct_partial ChiptuneInfo
 * @member {String} system
 * @member {String} game
 * @member {String} song
 * @member {String} author
 * @member {String} copyright
 * @member {String} comment
 * @member {String} dumper
 * @member {Real} length
 * @member {Real} intro_length
 * @member {Real} loop_length
 * @member {Real} play_length
 * @member {Real} fade_length
 * @member {Real} track
 * @member {Real} tracks
 * @member {Real} voices
 * @struct_end
 */

/**
 * @struct_partial ChiptuneState
 * @member {Real} track
 * @member {Real} seconds
 * @member {Real} rendered_seconds
 * @member {Real} rendered
 * @member {Real} heard
 * @member {Bool} finished
 * @member {Bool} ended
 * @member {Bool} fading
 * @struct_end
 */

/**
 * @enum_partial ChiptuneError
 * @member Ok
 * @member NoMusic
 * @member InvalidArgument
 * @member Failed
 * @enum_end
 */

/**
 * @enum_partial ChiptuneOption
 * @member Tempo
 * @member Gain
 * @member StereoDepth
 * @member Loop
 * @member Fade
 * @member Treble
 * @member Bass
 * @member Accuracy
 * @member IgnoreSilence
 * @member SampleRate
 * @member Length
 * @enum_end
 */

