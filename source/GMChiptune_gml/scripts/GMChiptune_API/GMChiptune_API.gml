// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum ChiptuneError
{
    Ok = 0,
    NoMusic = -1,
    InvalidArgument = -2,
    Failed = -3
}

enum ChiptuneOption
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
}

// #####################################################################
// # Constructors
// #####################################################################

/**
 * @returns {Struct.ChiptuneInfo}
 */
function ChiptuneInfo() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 1878707377;

    self.system = undefined;
    self.game = undefined;
    self.song = undefined;
    self.author = undefined;
    self.copyright = undefined;
    self.comment = undefined;
    self.dumper = undefined;
    self.length = undefined;
    self.intro_length = undefined;
    self.loop_length = undefined;
    self.play_length = undefined;
    self.fade_length = undefined;
    self.track = undefined;
    self.tracks = undefined;
    self.voices = undefined;

}

/**
 * @returns {Struct.ChiptuneState}
 */
function ChiptuneState() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 3864189834;

    self.track = undefined;
    self.seconds = undefined;
    self.rendered_seconds = undefined;
    self.rendered = undefined;
    self.heard = undefined;
    self.finished = undefined;
    self.ended = undefined;
    self.fading = undefined;

}

// #####################################################################
// # Codecs
// #####################################################################

/**
 * @func __ChiptuneInfo_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ChiptuneInfo} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ChiptuneInfo_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: system, type: String
        if (!is_string(self.system)) show_error($"{_where} :: self.system expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.system));
        buffer_write(_buffer, buffer_string, self.system);

        // field: game, type: String
        if (!is_string(self.game)) show_error($"{_where} :: self.game expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.game));
        buffer_write(_buffer, buffer_string, self.game);

        // field: song, type: String
        if (!is_string(self.song)) show_error($"{_where} :: self.song expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.song));
        buffer_write(_buffer, buffer_string, self.song);

        // field: author, type: String
        if (!is_string(self.author)) show_error($"{_where} :: self.author expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.author));
        buffer_write(_buffer, buffer_string, self.author);

        // field: copyright, type: String
        if (!is_string(self.copyright)) show_error($"{_where} :: self.copyright expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.copyright));
        buffer_write(_buffer, buffer_string, self.copyright);

        // field: comment, type: String
        if (!is_string(self.comment)) show_error($"{_where} :: self.comment expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.comment));
        buffer_write(_buffer, buffer_string, self.comment);

        // field: dumper, type: String
        if (!is_string(self.dumper)) show_error($"{_where} :: self.dumper expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.dumper));
        buffer_write(_buffer, buffer_string, self.dumper);

        // field: length, type: Float64
        if (!is_numeric(self.length)) show_error($"{_where} :: self.length expected number", true);
        buffer_write(_buffer, buffer_f64, self.length);

        // field: intro_length, type: Float64
        if (!is_numeric(self.intro_length)) show_error($"{_where} :: self.intro_length expected number", true);
        buffer_write(_buffer, buffer_f64, self.intro_length);

        // field: loop_length, type: Float64
        if (!is_numeric(self.loop_length)) show_error($"{_where} :: self.loop_length expected number", true);
        buffer_write(_buffer, buffer_f64, self.loop_length);

        // field: play_length, type: Float64
        if (!is_numeric(self.play_length)) show_error($"{_where} :: self.play_length expected number", true);
        buffer_write(_buffer, buffer_f64, self.play_length);

        // field: fade_length, type: Float64
        if (!is_numeric(self.fade_length)) show_error($"{_where} :: self.fade_length expected number", true);
        buffer_write(_buffer, buffer_f64, self.fade_length);

        // field: track, type: Int32
        if (!is_numeric(self.track)) show_error($"{_where} :: self.track expected number", true);
        buffer_write(_buffer, buffer_s32, self.track);

        // field: tracks, type: Int32
        if (!is_numeric(self.tracks)) show_error($"{_where} :: self.tracks expected number", true);
        buffer_write(_buffer, buffer_s32, self.tracks);

        // field: voices, type: Int32
        if (!is_numeric(self.voices)) show_error($"{_where} :: self.voices expected number", true);
        buffer_write(_buffer, buffer_s32, self.voices);

    }
}

/**
 * @func __ChiptuneInfo_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ChiptuneInfo}
 * @ignore
 */
function __ChiptuneInfo_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ChiptuneInfo();
    with (_inst)
    {
        // field: system, type: String
        buffer_read(_buffer, buffer_u32);
        self.system = buffer_read(_buffer, buffer_string);

        // field: game, type: String
        buffer_read(_buffer, buffer_u32);
        self.game = buffer_read(_buffer, buffer_string);

        // field: song, type: String
        buffer_read(_buffer, buffer_u32);
        self.song = buffer_read(_buffer, buffer_string);

        // field: author, type: String
        buffer_read(_buffer, buffer_u32);
        self.author = buffer_read(_buffer, buffer_string);

        // field: copyright, type: String
        buffer_read(_buffer, buffer_u32);
        self.copyright = buffer_read(_buffer, buffer_string);

        // field: comment, type: String
        buffer_read(_buffer, buffer_u32);
        self.comment = buffer_read(_buffer, buffer_string);

        // field: dumper, type: String
        buffer_read(_buffer, buffer_u32);
        self.dumper = buffer_read(_buffer, buffer_string);

        // field: length, type: Float64
        self.length = buffer_read(_buffer, buffer_f64);

        // field: intro_length, type: Float64
        self.intro_length = buffer_read(_buffer, buffer_f64);

        // field: loop_length, type: Float64
        self.loop_length = buffer_read(_buffer, buffer_f64);

        // field: play_length, type: Float64
        self.play_length = buffer_read(_buffer, buffer_f64);

        // field: fade_length, type: Float64
        self.fade_length = buffer_read(_buffer, buffer_f64);

        // field: track, type: Int32
        self.track = buffer_read(_buffer, buffer_s32);

        // field: tracks, type: Int32
        self.tracks = buffer_read(_buffer, buffer_s32);

        // field: voices, type: Int32
        self.voices = buffer_read(_buffer, buffer_s32);

    }

    return _inst;
}

/**
 * @func __ChiptuneState_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ChiptuneState} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ChiptuneState_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: track, type: Int32
        if (!is_numeric(self.track)) show_error($"{_where} :: self.track expected number", true);
        buffer_write(_buffer, buffer_s32, self.track);

        // field: seconds, type: Float64
        if (!is_numeric(self.seconds)) show_error($"{_where} :: self.seconds expected number", true);
        buffer_write(_buffer, buffer_f64, self.seconds);

        // field: rendered_seconds, type: Float64
        if (!is_numeric(self.rendered_seconds)) show_error($"{_where} :: self.rendered_seconds expected number", true);
        buffer_write(_buffer, buffer_f64, self.rendered_seconds);

        // field: rendered, type: Float64
        if (!is_numeric(self.rendered)) show_error($"{_where} :: self.rendered expected number", true);
        buffer_write(_buffer, buffer_f64, self.rendered);

        // field: heard, type: Float64
        if (!is_numeric(self.heard)) show_error($"{_where} :: self.heard expected number", true);
        buffer_write(_buffer, buffer_f64, self.heard);

        // field: finished, type: Bool
        if (!is_bool(self.finished)) show_error($"{_where} :: self.finished expected bool", true);
        buffer_write(_buffer, buffer_bool, self.finished);

        // field: ended, type: Bool
        if (!is_bool(self.ended)) show_error($"{_where} :: self.ended expected bool", true);
        buffer_write(_buffer, buffer_bool, self.ended);

        // field: fading, type: Bool
        if (!is_bool(self.fading)) show_error($"{_where} :: self.fading expected bool", true);
        buffer_write(_buffer, buffer_bool, self.fading);

    }
}

/**
 * @func __ChiptuneState_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ChiptuneState}
 * @ignore
 */
function __ChiptuneState_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ChiptuneState();
    with (_inst)
    {
        // field: track, type: Int32
        self.track = buffer_read(_buffer, buffer_s32);

        // field: seconds, type: Float64
        self.seconds = buffer_read(_buffer, buffer_f64);

        // field: rendered_seconds, type: Float64
        self.rendered_seconds = buffer_read(_buffer, buffer_f64);

        // field: rendered, type: Float64
        self.rendered = buffer_read(_buffer, buffer_f64);

        // field: heard, type: Float64
        self.heard = buffer_read(_buffer, buffer_f64);

        // field: finished, type: Bool
        self.finished = bool(buffer_read(_buffer, buffer_bool));

        // field: ended, type: Bool
        self.ended = bool(buffer_read(_buffer, buffer_bool));

        // field: fading, type: Bool
        self.fading = bool(buffer_read(_buffer, buffer_bool));

    }

    return _inst;
}

// #####################################################################
// # Functions
// #####################################################################

// Skipping function chiptune_get_version (no wrapper is required)


// Skipping function chiptune_library_version (no wrapper is required)


// Skipping function chiptune_is_ready (no wrapper is required)


// Skipping function chiptune_preferred_rate (no wrapper is required)


// Skipping function chiptune_last_error (no wrapper is required)


// Skipping function chiptune_extensions (no wrapper is required)


// Skipping function chiptune_shutdown (no wrapper is required)


/**
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @returns {String}
 */
function chiptune_probe(_buffer, _offset, _size)
{
    var __available__ = __GMChiptune_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);

    // param: _offset, type: optional<Float64>
    if (is_undefined(_offset))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
        buffer_write(__args_buffer__, buffer_f64, _offset);
    }

    // param: _size, type: optional<Float64>
    if (is_undefined(_size))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
        buffer_write(__args_buffer__, buffer_f64, _size);
    }

    __GMChiptune_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));
    var __return_value__ = __chiptune_probe(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @returns {Real}
 */
function chiptune_load_buffer(_buffer, _offset, _size)
{
    var __available__ = __GMChiptune_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);

    // param: _offset, type: optional<Float64>
    if (is_undefined(_offset))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
        buffer_write(__args_buffer__, buffer_f64, _offset);
    }

    // param: _size, type: optional<Float64>
    if (is_undefined(_size))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
        buffer_write(__args_buffer__, buffer_f64, _size);
    }

    __GMChiptune_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));
    var __return_value__ = __chiptune_load_buffer(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _music
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @returns {Real}
 */
function chiptune_load_playlist(_music, _buffer, _offset, _size)
{
    var __available__ = __GMChiptune_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _music, type: Float64
    if (!is_numeric(_music)) show_error($"{_GMFUNCTION_} :: _music expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _music);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);

    // param: _offset, type: optional<Float64>
    if (is_undefined(_offset))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
        buffer_write(__args_buffer__, buffer_f64, _offset);
    }

    // param: _size, type: optional<Float64>
    if (is_undefined(_size))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
        buffer_write(__args_buffer__, buffer_f64, _size);
    }

    __GMChiptune_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));
    var __return_value__ = __chiptune_load_playlist(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function chiptune_free (no wrapper is required)


// Skipping function chiptune_exists (no wrapper is required)


// Skipping function chiptune_count (no wrapper is required)


// Skipping function chiptune_track_count (no wrapper is required)


/**
 * @param {Real} _music
 * @param {Real} _track
 * @returns {Struct.ChiptuneInfo}
 */
function chiptune_get_info(_music, _track)
{
    var __available__ = __GMChiptune_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _music, type: Float64
    if (!is_numeric(_music)) show_error($"{_GMFUNCTION_} :: _music expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _music);

    // param: _track, type: optional<Int32>
    if (is_undefined(_track))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_numeric(_track)) show_error($"{_GMFUNCTION_} :: _track expected number", true);
        buffer_write(__args_buffer__, buffer_s32, _track);
    }

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __chiptune_get_info(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__), buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    __result__ = __ChiptuneInfo_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    return __result__;
}

// Skipping function chiptune_get_warning (no wrapper is required)


// Skipping function chiptune_start_track (no wrapper is required)


// Skipping function chiptune_get_track (no wrapper is required)


// Skipping function chiptune_set_option (no wrapper is required)


// Skipping function chiptune_get_option (no wrapper is required)


// Skipping function chiptune_set_fade (no wrapper is required)


/**
 * @param {Real} _music
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _frames
 * @returns {Real}
 */
function chiptune_render(_music, _buffer, _offset, _frames)
{
    var __available__ = __GMChiptune_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _music, type: Float64
    if (!is_numeric(_music)) show_error($"{_GMFUNCTION_} :: _music expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _music);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);

    // param: _offset, type: Float64
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _offset);

    // param: _frames, type: Int32
    if (!is_numeric(_frames)) show_error($"{_GMFUNCTION_} :: _frames expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _frames);

    __GMChiptune_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));
    var __return_value__ = __chiptune_render(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function chiptune_sync (no wrapper is required)


// Skipping function chiptune_drop_pending (no wrapper is required)


/**
 * @param {Real} _music
 * @returns {Struct.ChiptuneState}
 */
function chiptune_get_state(_music)
{
    var __available__ = __GMChiptune_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __chiptune_get_state(_music, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    __result__ = __ChiptuneState_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    return __result__;
}

// Skipping function chiptune_is_finished (no wrapper is required)


// Skipping function chiptune_get_rendered (no wrapper is required)


// Skipping function chiptune_seek (no wrapper is required)


// Skipping function chiptune_voice_count (no wrapper is required)


// Skipping function chiptune_voice_name (no wrapper is required)


// Skipping function chiptune_voice_mute (no wrapper is required)


// Skipping function chiptune_voice_is_muted (no wrapper is required)


// Skipping function chiptune_set_mute_mask (no wrapper is required)


// Skipping function chiptune_get_mute_mask (no wrapper is required)


/// @ignore
function __GMChiptune_get_decoders()
{
    static __decoders__ = [
        __ChiptuneInfo_decode,
        __ChiptuneState_decode
    ];
    return __decoders__;
}
/// @ignore
function __GMChiptune_is_available()
{
    static __available__ = extension_exists("GMChiptune");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export ChiptuneError, ChiptuneOption, ChiptuneInfo, ChiptuneState, chiptune_probe, chiptune_load_buffer, chiptune_load_playlist, chiptune_get_info, chiptune_render, chiptune_get_state
