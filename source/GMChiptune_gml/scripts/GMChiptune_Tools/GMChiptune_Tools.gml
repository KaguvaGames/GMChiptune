// GMChiptune: the player and other helpers in GML, on top of the chiptune_* functions. Copy this script with the extension.

/// Opens music from a file: an included file, or one in the save folder. Returns its number, or 0: chiptune_last_error() says why.
/// With _playlist, an .m3u playlist with the same name next to it (music.nsf + music.m3u) gives it track names and times
/// @param {String} _path
/// @param {Bool} _playlist read the .m3u next to it if there is one
function chiptune_load(_path, _playlist = false)
{
    var _b = __chiptune_read(_path);
    if (_b < 0) return __chiptune_empty(); // an empty buffer fails with a clear message
    var _music = chiptune_load_buffer(_b);
    buffer_delete(_b);
    if (_music > 0 && _playlist)
    {
        var _m3u = __chiptune_read(filename_change_ext(_path, ".m3u"));
        if (_m3u >= 0)
        {
            chiptune_load_playlist(_music, _m3u);
            buffer_delete(_m3u);
        }
    }
    return _music;
}

/// @ignore A file into a buffer, or -1
function __chiptune_read(_path)
{
    var _b = file_exists(_path) ? buffer_load(_path) : -1;
    // Linux and iPhone: the runner writes included files in small letters
    if (_b < 0 && file_exists(string_lower(_path))) _b = buffer_load(string_lower(_path));
    if (_b >= 0 && buffer_get_size(_b) == 0)
    {
        buffer_delete(_b);
        _b = -1;
    }
    return _b;
}

/// @ignore
function __chiptune_empty()
{
    var _b = buffer_create(1, buffer_fixed, 1);
    var _music = chiptune_load_buffer(_b, 0, 0);
    buffer_delete(_b);
    return _music;
}

/// Only these voices, or all again with undefined
/// @param {Real} _music
/// @param {Any} _voices a number, an array of numbers, or undefined
function chiptune_solo(_music, _voices)
{
    if (_voices == undefined)
    {
        chiptune_set_mute_mask(_music, 0);
        return;
    }
    if (!is_array(_voices)) _voices = [_voices];
    var _mask = (1 << chiptune_voice_count(_music)) - 1;
    for (var _i = 0; _i < array_length(_voices); _i++) _mask &= ~(1 << _voices[_i]);
    chiptune_set_mute_mask(_music, _mask);
}

/// "3:05" from seconds
/// @param {Real} _seconds
function chiptune_time_text(_seconds)
{
    if (_seconds < 0) return "?";
    var _s = floor(_seconds);
    return string(_s div 60) + ":" + string_replace_all(string_format(_s mod 60, 2, 0), " ", "0");
}

/// A GameMaker sound made by GMChiptune. Play .sound like any other; destroy() when it is no longer needed
/// @param {Id.Buffer} _buffer buffer_s16 stereo; it belongs to this from now on
/// @param {Real} _frames
/// @param {Real} _rate
function ChiptuneSound(_buffer, _frames, _rate) constructor
{
    buffer = _buffer;
    frames = _frames;
    rate = _rate;
    seconds = _frames / _rate;
    sound = audio_create_buffer_sound(_buffer, buffer_s16, _rate, 0, _frames * 4, audio_stereo);

    static destroy = function()
    {
        if (sound < 0) return;
        audio_stop_sound(sound);
        audio_free_buffer_sound(sound);
        array_push(__chiptune_bin(), { buffer: buffer, since: current_time, tries: 0 });
        sound = -1;
        buffer = -1;
        __chiptune_wake();
    };
}

/// The track from where it is, as buffer_s16 stereo. Works it out at once: a minute takes about 0.05 to 0.5 seconds.
/// Returns { buffer, frames, rate }: delete the buffer when you are done. frames is 0 when there was nothing
/// @param {Real} _music
/// @param {Real} _longest seconds (a track with Loop 1 never ends by itself)
function chiptune_track_buffer(_music, _longest = 600)
{
    var _rate = chiptune_get_option(_music, ChiptuneOption.SampleRate);
    var _most = floor(max(0, _longest) * _rate);
    var _room = min(_most, _rate * 60);
    var _b = buffer_create(max(4, _room * 4), buffer_fixed, 4);
    var _n = 0;
    while (_n < _most)
    {
        if (_n == _room)
        {
            _room = min(_most, _room * 2);
            buffer_resize(_b, _room * 4);
        }
        var _got = chiptune_render(_music, _b, _n * 4, min(_room - _n, _rate * 10));
        if (_got <= 0) break;
        _n += _got;
    }
    buffer_set_used_size(_b, buffer_get_size(_b));
    return { buffer: _b, frames: _n, rate: _rate };
}

/// A whole track as a GameMaker sound, for a short jingle or sound effect without any delay. It starts the track, and leaves the music
/// at its start. Returns a ChiptuneSound, or undefined
/// @param {Real} _music
/// @param {Real} _track from 0
/// @param {Real} _longest seconds
function chiptune_track_sound(_music, _track, _longest = 60)
{
    var _rate = chiptune_get_option(_music, ChiptuneOption.SampleRate);
    if (_rate <= 0 || chiptune_start_track(_music, _track) != ChiptuneError.Ok) return undefined;
    var _all = chiptune_track_buffer(_music, _longest);
    chiptune_start_track(_music, _track);
    chiptune_drop_pending(_music);
    var _n = _all.frames;
    if (_n <= 0)
    {
        buffer_delete(_all.buffer);
        return undefined;
    }
    var _fit = buffer_create(_n * 4, buffer_fixed, 4);
    buffer_copy(_all.buffer, 0, _n * 4, _fit, 0);
    buffer_set_used_size(_fit, _n * 4);
    buffer_delete(_all.buffer);
    return new ChiptuneSound(_fit, _n, _rate);
}

/// Writes the track from where it is into a .wav file. Returns the seconds written
/// @param {Real} _music
/// @param {String} _path in the save folder
/// @param {Real} _longest seconds
function chiptune_track_wav(_music, _path, _longest = 600)
{
    var _all = chiptune_track_buffer(_music, _longest);
    var _bytes = _all.frames * 4;
    if (_bytes > 0)
    {
        var _w = buffer_create(44 + _bytes, buffer_fixed, 1);
        buffer_write(_w, buffer_text, "RIFF");
        buffer_write(_w, buffer_u32, 36 + _bytes);
        buffer_write(_w, buffer_text, "WAVEfmt ");
        buffer_write(_w, buffer_u32, 16);
        buffer_write(_w, buffer_u16, 1);
        buffer_write(_w, buffer_u16, 2);
        buffer_write(_w, buffer_u32, _all.rate);
        buffer_write(_w, buffer_u32, _all.rate * 4);
        buffer_write(_w, buffer_u16, 4);
        buffer_write(_w, buffer_u16, 16);
        buffer_write(_w, buffer_text, "data");
        buffer_write(_w, buffer_u32, _bytes);
        buffer_copy(_all.buffer, 0, _bytes, _w, 44);
        buffer_set_used_size(_w, 44 + _bytes);
        buffer_save(_w, _path);
        buffer_delete(_w);
    }
    buffer_delete(_all.buffer);
    return _all.frames / _all.rate;
}

// ---------------------------------------------------------------------------------------------------------------------
// The player
// ---------------------------------------------------------------------------------------------------------------------

/// Plays music through GameMaker's audio. It looks after itself every frame until destroy().
///
///     music = chiptune_load("music.nsf");
///     player = new ChiptunePlayer(music, { track: 2, loop: true });
///     player.play();
///     ...
///     player.destroy();      // Clean Up: frees the music too, unless own_music is false
///
/// @param {Real} _music from chiptune_load
/// @param {Struct} _options any of the fields below that are no counters, and track (from 0) and loop (true = never ends)
function ChiptunePlayer(_music, _options = undefined) constructor
{
    music = _music;
    gain = 1;                // of the sound: changes at once, also while it plays
    ahead = 0.15;            // seconds of sound that wait in the queue, at least. Less = changes are heard sooner, more = safer on slow frames
    ahead_most = 1;          // it grows by itself up to this when frames are slow
    priority = 100;
    emitter = undefined;     // an audio emitter, for a place in the world or for a bus with effects
    own_music = true;        // destroy() frees the music

    // Read these
    gaps = 0;                // how often the queue ran empty
    waiting = 0;             // seconds of sound in the queue now: how long a change takes until it is heard

    __sound = -1;
    __queue = -1;
    __playing = false;
    __paused = false;
    __pieces = [];           // { buffer, start, finish }: GameMaker reads them while they play
    __speed = 1;             // of the clock. For tests
    __piece = 0.05;          // seconds that go into the queue at once, at least: with many small ones GameMaker's sound has dropouts
    __at = 0;                // frames: where GameMaker said it is
    __in = -1;               // frames: what it said last
    __lost = 0;              // frames: how far around it to look
    __again = -1;            // frames: where pieces were queued a second time
    __rendered = 0;          // frames, as the engine counts them
    __base = 0;              // the first frame of this queue
    __heard = 0;             // frames
    __filled = 0;
    __need = 0;
    __fade_to = 1;
    __fade_now = 1;
    __fade_speed = 0;
    __fade_end = false;
    __rate = chiptune_preferred_rate();
    if (chiptune_get_option(music, ChiptuneOption.SampleRate) != __rate) chiptune_set_option(music, ChiptuneOption.SampleRate, __rate);

    if (is_struct(_options))
    {
        var _names = variable_struct_get_names(_options);
        for (var _i = 0; _i < array_length(_names); _i++)
        {
            switch (_names[_i])
            {
                case "track": chiptune_start_track(music, _options.track); break;
                case "loop": chiptune_set_option(music, ChiptuneOption.Loop, _options.loop ? 1 : 0); break;
                case "gain": gain = _options.gain; break;
                case "ahead": ahead = _options.ahead; break;
                case "ahead_most": ahead_most = _options.ahead_most; break;
                case "priority": priority = _options.priority; break;
                case "emitter": emitter = _options.emitter; break;
                case "own_music": own_music = _options.own_music; break;
                default: show_error("GMChiptune: ChiptunePlayer has no option called " + _names[_i], true);
            }
        }
    }
    __need = ahead;
    array_push(__chiptune_players(), self);
    __chiptune_wake();

    /// From where it is. After the end: the track from its start
    static play = function()
    {
        if (__paused)
        {
            pause(false);
            return;
        }
        if (__playing) return;
        if (chiptune_is_finished(music)) chiptune_start_track(music, chiptune_get_track(music));
        chiptune_drop_pending(music);
        __playing = true;
        __paused = false;
        update(0);
    };

    /// Silence at once, and back to the start of the track
    static stop = function()
    {
        __playing = false;
        __paused = false;
        __close();
        chiptune_start_track(music, chiptune_get_track(music));
        chiptune_drop_pending(music);
        __fade_now = 1;
        __fade_to = 1;
    };

    /// @param {Bool} _pause
    static pause = function(_pause = true)
    {
        if (_pause == __paused || !__playing) return;
        __paused = _pause;
        if (__sound < 0) return;
        if (_pause) audio_pause_sound(__sound);
        else audio_resume_sound(__sound);
    };

    static is_playing = function() { return __playing && !__paused; };
    static is_paused = function() { return __paused; };

    /// Goes to that second at once: what was waiting in the queue is not heard. Returns where it is
    /// @param {Real} _seconds
    static seek = function(_seconds)
    {
        __close();
        var _at = chiptune_seek(music, _seconds);
        chiptune_drop_pending(music);
        return _at;
    };

    /// Another track, from its start, at once. Returns a ChiptuneError
    /// @param {Real} _track from 0
    static start_track = function(_track)
    {
        __close();
        var _r = chiptune_start_track(music, _track);
        chiptune_drop_pending(music);
        return _r;
    };

    /// Where the player is in the track (what is heard now), in seconds
    static position = function() { return chiptune_get_state(music).seconds; };

    /// From silence to full in so many seconds
    /// @param {Real} _seconds
    static fade_in = function(_seconds)
    {
        __fade_now = 0;
        fade(1, _seconds);
        play();
    };

    /// To silence; then it stops
    /// @param {Real} _seconds
    static fade_out = function(_seconds)
    {
        fade(0, _seconds);
        __fade_end = true;
        if (_seconds <= 0) stop();
    };

    /// To another volume (times gain)
    /// @param {Real} _volume
    /// @param {Real} _seconds
    static fade = function(_volume, _seconds)
    {
        __fade_end = false;
        __fade_to = _volume;
        __fade_speed = _seconds > 0 ? abs(_volume - __fade_now) / _seconds : 0;
        if (_seconds <= 0) __fade_now = _volume;
    };

    /// Puts so many seconds of sound into the queue now. Before something that stops the game for a while, such as loading a room:
    /// the music goes on through it (not in browsers, where the sound stops with the game)
    /// @param {Real} _seconds
    static fill = function(_seconds)
    {
        if (!__playing || __paused) return;
        update(0);
        __fill(min(_seconds, 60));
    };

    /// Runs by itself every frame
    /// @param {Real} _passed seconds
    static update = function(_passed = delta_time / 1000000)
    {
        if (!__playing || __paused) return;
        var _web = os_browser != browser_not_a_browser;
        if (_web && !audio_system_is_available()) return; // browsers: no sound before the first press
        if (__sound >= 0)
        {
            __clock(_passed);
            if (!audio_is_playing(__sound) && __queue_again())
            {
                gaps++;
                __need = min(max(ahead_most - __piece, ahead), __need * 1.5);
            }
            else if (!audio_is_playing(__sound))
            {
                // It ran empty: over, or the game was too slow
                __heard = __rendered;
                var _over = chiptune_is_finished(music);
                __close_sound();
                if (_over)
                {
                    chiptune_sync(music, __rendered);
                    __playing = false;
                    return;
                }
                gaps++;
                __need = min(max(ahead_most - __piece, ahead), __need * 1.5);
            }
        }
        // __fill puts a piece more than this into it. Slow frames need more in the queue. That goes away again slowly
        __need = clamp(_passed * 2.5 + 0.05, max(ahead, __need - _passed * 0.02), max(ahead_most - __piece, ahead));
        __fill(__need);
        if (__sound < 0 && __queue >= 0) __start(_web);

        if (__fade_now != __fade_to)
        {
            var _step = __fade_speed * _passed;
            __fade_now = abs(__fade_to - __fade_now) <= _step ? __fade_to : __fade_now + sign(__fade_to - __fade_now) * _step;
            if (__fade_now == __fade_to && __fade_end)
            {
                stop();
                return;
            }
        }
        if (__sound >= 0) audio_sound_gain(__sound, gain * __fade_now, 0);
        chiptune_sync(music, __heard);
        waiting = (__rendered - __heard) / __rate;
        while (array_length(__pieces) > 0 && __pieces[0].finish < __heard - __rate)
        {
            __throw_away(__pieces[0]);
            array_delete(__pieces, 0, 1);
        }
    };

    static destroy = function()
    {
        var _all = __chiptune_players();
        for (var _i = array_length(_all) - 1; _i >= 0; _i--) if (_all[_i] == self) array_delete(_all, _i, 1);
        __playing = false;
        __paused = false;
        __close();
        if (own_music && music > 0) chiptune_free(music);
        music = 0;
    };

    /// How many frames were heard
    /// @ignore
    static __clock = function(_passed)
    {
        var _moved = _passed * __rate * __speed;
        __heard = min(__rendered, __heard + _moved);
        // The sound device has a clock of its own, and it can stumble: the game's time alone would go wrong little by little, and
        // the queue with it. GameMaker tells where it is inside the piece that plays, but not which one that is. It can only have
        // gone on, about as far as the time that passed (the same model as GMOpenMPT's player, tried against stumbling devices)
        if (!audio_is_playing(__sound)) return;
        var _in = audio_sound_get_track_position(__sound) * __rate;
        if (is_nan(_in) || _in <= 0) return; // browsers always say 0
        var _found = -1;
        if (_in == __in) _found = __at; // it stands still
        else
        {
            var _aim = __at + _moved, _least = __at - 64 - __lost, _most = _aim + 0.045 * __rate + __lost;
            for (var _i = array_length(__pieces) - 1; _i >= 0; _i--)
            {
                var _piece = __pieces[_i], _now = _piece.start + _in;
                if (_now < _least || _now > _most || _now > _piece.finish + 64) continue;
                if (_found < 0 || abs(_now - _aim) < abs(_found - _aim)) _found = _now;
            }
            if (_found >= 0) __lost = 0;
        }
        __in = _in;
        if (_found < 0)
        {
            // looks further around with every frame until it finds it again
            __at += _moved;
            __lost = min(__lost + _moved * 0.25, 0.5 * __rate);
            return;
        }
        __at = _found;
        // it goes on in steps of some ms: a little towards it each time
        __heard = clamp(__heard + (_found - __heard) * 0.1, 0, __rendered);
    };

    /// @ignore
    static __fill = function(_seconds)
    {
        // Below so many seconds it is filled up, by a whole piece more: no crumbs, and never less than asked for
        if (__queue >= 0 && __rendered - __heard >= _seconds * __rate) return;
        _seconds += min(__piece, _seconds / 2);
        var _want = floor(_seconds * __rate - (__rendered - __heard));
        if (chiptune_is_finished(music)) return;
        if (__queue < 0)
        {
            __queue = __chiptune_queue_create(__rate);
            __filled = current_time;
            __rendered = chiptune_get_rendered(music);
            __base = __rendered;
            __heard = __rendered;
            __at = __rendered;
            __in = -1;
            __lost = 0;
            __again = -1;
            _want = floor(_seconds * __rate);
        }
        var _b = buffer_create(_want * 4, buffer_fixed, 4);
        var _n = chiptune_render(music, _b, 0, _want);
        if (_n <= 0)
        {
            buffer_delete(_b);
            return;
        }
        buffer_set_used_size(_b, _want * 4);
        audio_queue_sound(__queue, _b, 0, _n * 4);
        __rendered += _n;
        array_push(__pieces, { buffer: _b, start: __rendered - _n, finish: __rendered });
    };

    /// @ignore
    static __start = function(_web)
    {
        // Browsers decode what was queued a moment later, and refuse to play a queue that is still empty
        if (_web && current_time - __filled < 60) return;
        if (array_length(__pieces) == 0) return;
        __sound = emitter == undefined ? audio_play_sound(__queue, priority, false) : audio_play_sound_on(emitter, __queue, false, priority);
        if (_web) __sound = __queue; // the id that audio_play_sound returns for a queue means nothing there
        if (_web && !audio_is_playing(__sound))
        {
            __sound = -1;
            __filled = current_time;
        }
    };

    /// The sound ended although there should be more: it ran empty just before the last pieces came, and they were never played.
    /// They go into a new queue
    /// @ignore
    static __queue_again = function()
    {
        if (__rendered - __heard < 0.03 * __rate) return false;
        var _first = -1;
        for (var _i = array_length(__pieces) - 1; _i >= 0 && _first < 0; _i--) if (__pieces[_i].start <= __heard) _first = _i;
        // once for each place: without a sound device it would go on for ever
        if (_first < 0 || __pieces[_first].start <= __again) return false;
        __again = __pieces[_first].start;
        audio_stop_sound(__sound);
        __chiptune_queue_free(__queue);
        __sound = -1;
        __queue = __chiptune_queue_create(__rate);
        __filled = current_time;
        for (var _i = _first; _i < array_length(__pieces); _i++)
        {
            var _piece = __pieces[_i];
            audio_queue_sound(__queue, _piece.buffer, 0, (_piece.finish - _piece.start) * 4);
        }
        __heard = __again;
        __at = __again;
        __in = -1;
        __lost = 0;
        return true;
    };

    /// @ignore
    static __throw_away = function(_piece)
    {
        array_push(__chiptune_bin(), { buffer: _piece.buffer, since: current_time, tries: 0 });
    };

    /// @ignore
    static __close_sound = function()
    {
        if (__sound >= 0) audio_stop_sound(__sound);
        if (__queue >= 0) __chiptune_queue_free(__queue);
        for (var _i = 0; _i < array_length(__pieces); _i++) __throw_away(__pieces[_i]);
        __sound = -1;
        __queue = -1;
        __pieces = [];
    };

    /// @ignore
    static __close = function()
    {
        __close_sound();
        waiting = 0;
    };
}

// ---------------------------------------------------------------------------------------------------------------------
// Inside
// ---------------------------------------------------------------------------------------------------------------------

/// @ignore
function __chiptune_players()
{
    static _all = [];
    return _all;
}

/// Buffers that a sound has played. GameMaker can still hold one for a moment after the sound was stopped, and deleting it then is
/// an error: they wait here for a second
/// @ignore
function __chiptune_bin()
{
    static _bin = [];
    return _bin;
}

/// Starts the time source that keeps players going and empties the bin. It ends when there is nothing left to do
/// @ignore
function __chiptune_wake()
{
    static _inside = { source: -1 };
    if (_inside.source != -1) return _inside;
    _inside.source = time_source_create(time_source_global, 1, time_source_units_frames, __chiptune_every_frame, [], -1);
    time_source_start(_inside.source);
    return _inside;
}

/// @ignore
function __chiptune_every_frame()
{
    var _all = __chiptune_players();
    var _passed = delta_time / 1000000;
    for (var _i = array_length(_all) - 1; _i >= 0; _i--) if (_i < array_length(_all)) _all[_i].update(_passed);

    var _bin = __chiptune_bin();
    while (array_length(_bin) > 0 && current_time - _bin[0].since > 1000)
    {
        var _old = _bin[0];
        array_delete(_bin, 0, 1);
        try
        {
            buffer_delete(_old.buffer);
        }
        catch (_e)
        {
            // still in use: again in a second, for a minute
            _old.since = current_time;
            _old.tries++;
            if (_old.tries < 60) array_push(_bin, _old);
            break;
        }
    }
    if (array_length(_all) == 0 && array_length(_bin) == 0)
    {
        var _inside = __chiptune_wake();
        time_source_destroy(_inside.source);
        _inside.source = -1;
    }
}

/// Makes or frees a play queue. In browsers GameMaker counts its queues wrong when one is freed before a later one, and then two
/// sounds can get the same queue: there the last one is always freed first, and the others wait for it
/// @ignore
function __chiptune_queue_create(_rate)
{
    var _queue = audio_create_play_queue(buffer_s16, _rate, audio_stereo);
    if (os_browser != browser_not_a_browser && _queue >= 0) array_push(__chiptune_web_queues(), { queue: _queue, used: true });
    return _queue;
}

/// @ignore
function __chiptune_queue_free(_queue)
{
    if (os_browser == browser_not_a_browser)
    {
        audio_free_play_queue(_queue);
        return;
    }
    var _all = __chiptune_web_queues();
    for (var _i = 0; _i < array_length(_all); _i++) if (_all[_i].queue == _queue) _all[_i].used = false;
    while (array_length(_all) > 0 && !array_last(_all).used)
    {
        var _last = array_pop(_all);
        audio_free_play_queue(_last.queue);
    }
}

/// @ignore
function __chiptune_web_queues()
{
    static _all = [];
    return _all;
}
