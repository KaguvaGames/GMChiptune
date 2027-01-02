// The autotest. The test music (tools/music/make_chips.py) is ours, and the sound that comes out is checked sample by sample: the same
// checksums as tests/core_test.cpp, on every platform. A part is a list of steps; between two steps some frames pass.

#macro CT_MIN_CHECKS 150 // fewer means a part did not run

/// file, type, system, tracks, voices, checksum of its first 3 seconds at 44100 Hz (tests/core_test.cpp prints the same ones)
function ct_files()
{
    return [
        ["ct_theme.nsf", "nsf", "Nintendo NES", 2, 5, "b1bbc19b"],
        ["ct_theme.nsfe", "nsfe", "Nintendo NES", 2, 5, "d954b07e"],
        ["ct_theme.gbs", "gbs", "Game Boy", 2, 4, "e54363e5"],
        ["ct_theme.vgm", "vgm", "Sega SMS/Genesis", 1, 8, "9b049ce3"],
        ["ct_theme_sms.vgz", "vgz", "Sega SMS/Genesis", 1, 4, "c5cd5f8e"],
        ["ct_theme.gym", "gym", "Sega Genesis", 1, 8, "46ea2a2d"],
        ["ct_theme.spc", "spc", "Super Nintendo", 1, 8, "aaba0f53"],
        ["ct_theme.hes", "hes", "PC Engine", 256, 6, "b75c4ae1"],
        ["ct_theme.kss", "kss", "MSX", 2, 8, "a29cb45f"],
        ["ct_theme.ay", "ay", "ZX Spectrum", 2, 4, "260a199c"],
        ["ct_theme.sap", "sap", "Atari XL", 2, 4, "20afc333"]];
}

function ct_start()
{
    global.ct_state = { passed: 0, failed: 0, lines: [], part: "", index: -1, steps: [], at: 0, frames: 0, done: false, before: 0, bad: 0, time: 0, parts: [], shared: {}, wait: undefined, since: 0 };
    array_push(global.ct_state.parts, ["facts", ct_facts], ["every format", ct_formats], ["voices", ct_voices], ["tracks and ends", ct_ends]);
    array_push(global.ct_state.parts, ["tempo, gain, rate", ct_options], ["seek", ct_seek], ["heard position", ct_heard], ["playlist", ct_playlist]);
    array_push(global.ct_state.parts, ["broken files", ct_broken], ["wrong arguments", ct_wrong], ["tools", ct_tools], ["the player", ct_player], ["shaders", ct_shaders], ["speed", ct_speed], ["shutdown", ct_shutdown]);
}
/// Frees what a part left open when the page is closed in the middle
function ct_stop()
{
    var _s = global.ct_state.shared;
    if (variable_struct_exists(_s, "player") && _s.player != undefined) _s.player.destroy();
    global.ct_state.done = true;
}
/// Call every frame until global.ct_state.done
function ct_step()
{
    var _t = global.ct_state;
    if (_t.done) return;
    _t.frames++;
    if (_t.wait != undefined)
    {
        var _w = _t.wait;
        if (!_w())
        {
            if (current_time - _t.since < 60000) return;
            ct_ok(false, "this never ended");
        }
        _t.wait = undefined;
        _t.frames = 0;
    }
    if (_t.frames < 3) return;
    _t.frames = 0;
    if (_t.at < array_length(_t.steps))
    {
        var _s = _t.steps[_t.at];
        _t.at++;
        _s();
        return;
    }
    if (_t.index >= 0)
    {
        ct_same(chiptune_count(), 0, "music left open");
        ct_log($"{_t.part}: {_t.passed + _t.failed - _t.before} checks, {_t.failed - _t.bad} bad, {(get_timer() - _t.time) div 1000} ms");
    }
    _t.index++;
    if (_t.index >= array_length(_t.parts))
    {
        _t.part = "";
        _t.done = true;
        return;
    }
    _t.part = _t.parts[_t.index][0];
    _t.before = _t.passed + _t.failed;
    _t.bad = _t.failed;
    _t.time = get_timer();
    _t.shared = {};
    _t.at = 0;
    _t.steps = [function() { var _f = global.ct_state.parts[global.ct_state.index][1]; _f(); }];
}
function ct_log(_line)
{
    array_push(global.ct_state.lines, _line);
    show_debug_message("GCT: " + _line);
}
function ct_ok(_good, _what)
{
    if (_good)
    {
        global.ct_state.passed++;
        return true;
    }
    global.ct_state.failed++;
    if (global.ct_state.failed - global.ct_state.bad <= 12) ct_log($"  FAILED {global.ct_state.part}: {_what}   [{chiptune_last_error()}]");
    return false;
}
function ct_same(_value, _expected, _what) { return ct_ok(_value == _expected, $"{_what}: \"{_value}\", expected \"{_expected}\""); }
function ct_near(_value, _expected, _error, _what) { return ct_ok(is_numeric(_value) && abs(_value - _expected) <= _error, $"{_what}: {_value}, expected {_expected}"); }
/// A ChiptuneError, with words in chiptune_last_error when it isn't Ok
function ct_code(_code, _expected, _what) { return ct_ok(_code == _expected && (chiptune_last_error() != "") == (_expected != 0), $"{_what}: {_code}, expected {_expected}"); }
/// Another step of this part
function ct_then(_step) { array_push(global.ct_state.steps, _step); }
/// The next step waits until this returns true
function ct_until(_test)
{
    global.ct_state.wait = _test;
    global.ct_state.since = current_time;
}
/// Opens a test file at 44100 Hz (the rate of the checksums)
function ct_open(_name, _rate = 44100)
{
    var _music = chiptune_load("chiptune_test/" + _name);
    ct_ok(_music != 0, "open " + _name);
    if (_music != 0) chiptune_set_option(_music, ChiptuneOption.SampleRate, _rate);
    return _music;
}
/// Works out so many seconds as the engine test does (pieces of 0.1 s). Returns { buffer, frames }: give it to ct_drop
function ct_render(_music, _seconds, _piece = 4410)
{
    var _rate = chiptune_get_option(_music, ChiptuneOption.SampleRate);
    var _want = round(_seconds * _rate);
    var _b = buffer_create(max(4, _want * 4), buffer_fixed, 4);
    var _n = 0;
    while (_n < _want)
    {
        var _got = chiptune_render(_music, _b, _n * 4, min(_piece, _want - _n));
        if (_got <= 0) break;
        _n += _got;
    }
    return { buffer: _b, frames: _n };
}
function ct_drop(_r) { buffer_delete(_r.buffer); }
/// The checksum of what was rendered, as 8 hex digits like the engine test. GameMaker's buffer_crc32 leaves out CRC-32's last step
/// (all bits turned over): done here, so the numbers are the usual CRC-32 ones
function ct_crc(_r)
{
    var _c = buffer_crc32(_r.buffer, 0, _r.frames * 4);
    _c = (~_c) & 0xFFFFFFFF;
    var _hex = "";
    repeat (8)
    {
        _hex = string_char_at("0123456789abcdef", (_c & 15) + 1) + _hex;
        _c = _c >> 4;
    }
    return _hex;
}
/// Root mean square of every 7th sample
function ct_rms(_r)
{
    var _sum = 0, _n = 0;
    for (var _i = 0; _i < _r.frames * 2; _i += 7)
    {
        var _v = buffer_peek(_r.buffer, _i * 2, buffer_s16);
        _sum += _v * _v;
        _n++;
    }
    return _n > 0 ? sqrt(_sum / _n) : 0;
}
/// Works out seconds until the music finishes, in pieces of a second. Returns the frames
function ct_to_end(_music, _longest)
{
    var _rate = chiptune_get_option(_music, ChiptuneOption.SampleRate);
    var _b = buffer_create(_rate * 4, buffer_fixed, 4);
    var _n = 0;
    while (_n < _longest * _rate)
    {
        var _got = chiptune_render(_music, _b, 0, _rate);
        if (_got <= 0) break;
        _n += _got;
    }
    buffer_delete(_b);
    return _n;
}
function ct_load_bytes(_name)
{
    var _b = buffer_load("chiptune_test/" + _name);
    if (_b < 0) _b = buffer_load(string_lower("chiptune_test/" + _name));
    return _b;
}

// ------------------------------------------------------------------------------------------------------------------------- parts

/// A phone may refuse a shader that a computer takes
function ct_shaders()
{
    var _all = [shd_ct_room, shd_ct_voxel, shd_ct_glow, shd_ct_waves];
    for (var _i = 0; _i < array_length(_all); _i++) ct_ok(shader_is_compiled(_all[_i]), $"{shader_get_name(_all[_i])} compiled"); // (a browser has no names of shaders)
}

function ct_facts()
{
    ct_same(chiptune_get_version(), "1.0.0", "version");
    ct_same(chiptune_library_version(), "0.6.6", "libgme's version");
    ct_ok(chiptune_is_ready(), "ready");
    var _rate = chiptune_preferred_rate();
    ct_ok(_rate >= 22050 && _rate <= 96000, $"preferred rate {_rate}");
    var _types = string_split(chiptune_extensions(), ";");
    var _all = ["nsf", "nsfe", "spc", "gbs", "vgm", "vgz", "gym", "hes", "kss", "ay", "sap"];
    for (var _i = 0; _i < array_length(_all); _i++) ct_ok(array_contains(_types, _all[_i]), "it knows ." + _all[_i]);
    ct_same(chiptune_count(), 0, "no music open");
    ct_same(chiptune_last_error(), "", "no error yet");
}

function ct_formats()
{
    var _files = ct_files();
    for (var _i = 0; _i < array_length(_files); _i++)
    {
        var _f = _files[_i];
        var _bytes = ct_load_bytes(_f[0]);
        ct_same(chiptune_probe(_bytes), _f[1], _f[0] + " type");
        buffer_delete(_bytes);
        var _m = ct_open(_f[0]);
        if (_m == 0) continue;
        var _info = chiptune_get_info(_m);
        ct_same(_info.system, _f[2], _f[0] + " system");
        ct_same(_info.tracks, _f[3], _f[0] + " tracks");
        ct_same(chiptune_track_count(_m), _f[3], _f[0] + " track count");
        ct_same(chiptune_voice_count(_m), _f[4], _f[0] + " voices");
        ct_ok(chiptune_voice_name(_m, 0) != "", _f[0] + " voice name");
        if (_f[1] != "hes" && _f[1] != "kss" && _f[1] != "gym") ct_same(_info.author, "Kaguva", _f[0] + " author");
        var _r = ct_render(_m, 3);
        ct_same(_r.frames, 132300, _f[0] + " 3 seconds");
        var _rms = ct_rms(_r);
        ct_ok(_rms > 300, $"{_f[0]} sounds ({_rms})");
        ct_same(ct_crc(_r), _f[5], _f[0] + " the same samples as everywhere");
        ct_drop(_r);
        ct_ok(chiptune_free(_m), _f[0] + " freed");
    }
}

function ct_voices()
{
    var _names = ["ct_theme.nsf", "ct_theme.vgm", "ct_theme.spc"];
    for (var _k = 0; _k < 3; _k++)
    {
        var _m = ct_open(_names[_k]);
        var _n = chiptune_voice_count(_m);
        // all muted: silence, the same checksum as zeros
        ct_code(chiptune_voice_mute(_m, -1, true), ChiptuneError.Ok, "mute all");
        ct_same(chiptune_get_mute_mask(_m), (1 << _n) - 1, _names[_k] + " mask of all");
        chiptune_start_track(_m, 0);
        var _r = ct_render(_m, 1);
        var _zero = buffer_create(_r.frames * 4, buffer_fixed, 4);
        buffer_fill(_zero, 0, buffer_u8, 0, _r.frames * 4);
        ct_ok(_r.frames > 0 && buffer_crc32(_r.buffer, 0, _r.frames * 4) == buffer_crc32(_zero, 0, _r.frames * 4), _names[_k] + " all muted is silent");
        buffer_delete(_zero);
        ct_drop(_r);
        // each voice alone: at least two of them sound
        var _sounding = 0;
        for (var _v = 0; _v < _n; _v++)
        {
            chiptune_solo(_m, _v);
            ct_ok(!chiptune_voice_is_muted(_m, _v) && (_n < 2 || chiptune_voice_is_muted(_m, (_v + 1) mod _n)), _names[_k] + " solo mutes the others");
            chiptune_start_track(_m, 0);
            _r = ct_render(_m, 2);
            if (ct_rms(_r) > 50) _sounding++;
            ct_drop(_r);
        }
        ct_ok(_sounding >= 2, $"{_names[_k]}: {_sounding} voices sound alone");
        chiptune_solo(_m, undefined);
        ct_same(chiptune_get_mute_mask(_m), 0, _names[_k] + " none muted");
        ct_code(chiptune_set_mute_mask(_m, 1), ChiptuneError.Ok, "mask");
        ct_ok(chiptune_voice_is_muted(_m, 0) && !chiptune_voice_is_muted(_m, 1), _names[_k] + " mask 1 = voice 0");
        chiptune_free(_m);
    }
}

function ct_ends()
{
    var _m = ct_open("ct_theme.nsfe");
    ct_same(chiptune_get_info(_m, 1).song, "Short Jingle (NSFe)", "track 1's title");
    var _i = chiptune_get_info(_m, 0);
    ct_same(_i.song, "Kaguva Theme (NSFe)", "track 0's title");
    ct_same(_i.length, 16, "track 0 is 16 s");
    ct_same(_i.play_length, 16, "it plays 16 s");
    ct_same(_i.fade_length, 8, "then a fade of 8 s (libgme 0.6.6 does not read NSFe's fade chunk)");
    // the jingle ends by itself: 6 seconds of silence after it
    ct_code(chiptune_start_track(_m, 1), ChiptuneError.Ok, "start track 1");
    ct_same(chiptune_get_track(_m), 1, "track 1 plays");
    var _n = ct_to_end(_m, 30);
    ct_ok(chiptune_is_finished(_m) && _n < 44100 * 12, $"the jingle ends ({_n / 44100} s)");
    // track 0 with Loop 0 ends exactly at length + fade
    chiptune_start_track(_m, 0);
    _n = ct_to_end(_m, 40);
    ct_ok(chiptune_is_finished(_m) && _n == 44100 * 24, $"the theme ends at 16 + 8 s ({_n} frames)");
    var _s = chiptune_get_state(_m);
    ct_ok(_s.finished && _s.ended && _s.fading, "finished, ended, fading");
    // Loop 1: never
    chiptune_set_option(_m, ChiptuneOption.Loop, 1);
    chiptune_start_track(_m, 0);
    _n = ct_to_end(_m, 30);
    ct_ok(!chiptune_is_finished(_m) && _n == 44100 * 30, "Loop 1 goes on");
    // by hand: from 1 s, 1 s long
    ct_code(chiptune_set_fade(_m, 1, 1), ChiptuneError.Ok, "set fade");
    chiptune_start_track(_m, 0);
    chiptune_set_fade(_m, 1, 1);
    _n = ct_to_end(_m, 30);
    ct_same(_n, 44100 * 2, "a fade from 1 s for 1 s ends at 2 s");
    // Length and Fade options
    chiptune_set_option(_m, ChiptuneOption.Loop, 0);
    chiptune_set_option(_m, ChiptuneOption.Length, 3);
    chiptune_set_option(_m, ChiptuneOption.Fade, 0.5);
    chiptune_start_track(_m, 0);
    _n = ct_to_end(_m, 30);
    ct_same(_n, round(44100 * 3.5), "Length 3 + Fade 0.5");
    ct_code(chiptune_start_track(_m, 5), ChiptuneError.InvalidArgument, "there is no track 5");
    chiptune_free(_m);
}

function ct_options()
{
    var _m = ct_open("ct_theme.nsfe");
    ct_code(chiptune_set_option(_m, ChiptuneOption.Tempo, 2), ChiptuneError.Ok, "tempo 2");
    chiptune_start_track(_m, 0);
    var _r = ct_render(_m, 1);
    ct_near(chiptune_get_state(_m).rendered_seconds, 2, 0.01, "tempo 2: 1 s of sound is 2 s of the track");
    ct_drop(_r);
    ct_code(chiptune_set_option(_m, ChiptuneOption.Tempo, 9), ChiptuneError.InvalidArgument, "tempo 9 is refused");
    ct_same(chiptune_get_option(_m, ChiptuneOption.Tempo), 2, "tempo stays 2");
    chiptune_set_option(_m, ChiptuneOption.Tempo, 1);
    // gain
    chiptune_start_track(_m, 0);
    _r = ct_render(_m, 2);
    var _full = ct_rms(_r);
    ct_drop(_r);
    ct_code(chiptune_set_option(_m, ChiptuneOption.Gain, 0.5), ChiptuneError.Ok, "gain 0.5");
    chiptune_start_track(_m, 0);
    _r = ct_render(_m, 2);
    ct_near(ct_rms(_r) * 2, _full, _full * 0.01, "gain 0.5 halves the sound");
    ct_drop(_r);
    chiptune_set_option(_m, ChiptuneOption.Gain, 1);
    // sample rate
    ct_code(chiptune_set_option(_m, ChiptuneOption.SampleRate, 22050), ChiptuneError.Ok, "rate 22050");
    ct_same(chiptune_get_option(_m, ChiptuneOption.SampleRate), 22050, "rate is 22050");
    _r = ct_render(_m, 1);
    ct_same(_r.frames, 22050, "1 s at 22050");
    ct_near(chiptune_get_state(_m).rendered_seconds, 1, 0.001, "1 s of the track");
    ct_drop(_r);
    ct_code(chiptune_set_option(_m, ChiptuneOption.SampleRate, 1000), ChiptuneError.InvalidArgument, "rate 1000 is refused");
    // the others take their values
    var _set = [[ChiptuneOption.StereoDepth, 0.5], [ChiptuneOption.Treble, -10], [ChiptuneOption.Bass, 100], [ChiptuneOption.Accuracy, 1], [ChiptuneOption.IgnoreSilence, 1]];
    for (var _i = 0; _i < array_length(_set); _i++)
    {
        ct_code(chiptune_set_option(_m, _set[_i][0], _set[_i][1]), ChiptuneError.Ok, $"option {_set[_i][0]}");
        ct_same(chiptune_get_option(_m, _set[_i][0]), _set[_i][1], $"option {_set[_i][0]} reads back");
    }
    ct_code(chiptune_set_option(_m, 99, 1), ChiptuneError.InvalidArgument, "no option 99");
    chiptune_free(_m);
}

function ct_seek()
{
    var _names = ["ct_theme.nsf", "ct_theme.vgm", "ct_theme.spc", "ct_theme.gbs"];
    for (var _k = 0; _k < array_length(_names); _k++)
    {
        var _m = ct_open(_names[_k]);
        ct_near(chiptune_seek(_m, 2), 2, 0.05, _names[_k] + " seek to 2 s");
        var _r = ct_render(_m, 1), _a = ct_crc(_r);
        ct_drop(_r);
        chiptune_seek(_m, 0.5);
        chiptune_seek(_m, 2);
        _r = ct_render(_m, 1);
        ct_same(ct_crc(_r), _a, _names[_k] + " the same sound at 2 s, however it got there");
        ct_drop(_r);
        chiptune_free(_m);
    }
}

function ct_heard()
{
    var _m = ct_open("ct_theme.nsfe");
    var _before = chiptune_get_rendered(_m);
    var _r = ct_render(_m, 1);
    ct_drop(_r);
    ct_same(chiptune_get_rendered(_m) - _before, 44100, "1 s rendered");
    ct_code(chiptune_sync(_m, _before + 22050), ChiptuneError.Ok, "sync");
    var _s = chiptune_get_state(_m);
    ct_near(_s.seconds, 0.5, 0.001, "half heard = 0.5 s");
    ct_near(_s.rendered_seconds, 1, 0.001, "rendered 1 s");
    ct_ok(!_s.ended && !_s.finished, "not over");
    ct_code(chiptune_drop_pending(_m), ChiptuneError.Ok, "drop what waits");
    _s = chiptune_get_state(_m);
    ct_same(_s.heard, _s.rendered, "nothing waits");
    chiptune_free(_m);
}

function ct_playlist()
{
    var _m = chiptune_load("chiptune_test/ct_theme.nsf", true);
    ct_ok(_m != 0, "open with its playlist");
    ct_same(chiptune_get_info(_m, 0).song, "Theme from the playlist", "title from the playlist");
    ct_same(chiptune_get_info(_m, 1).song, "Jingle from the playlist", "second title");
    ct_same(chiptune_get_info(_m, 0).length, 16, "time from the playlist");
    chiptune_free(_m);
    _m = ct_open("ct_theme.nsf");
    ct_same(chiptune_get_info(_m, 0).song, "", "without it no title");
    var _junk = buffer_create(64, buffer_fixed, 1);
    buffer_fill(_junk, 0, buffer_u8, 0x7f, 64);
    chiptune_load_playlist(_m, _junk);
    ct_ok(chiptune_exists(_m), "a junk playlist breaks nothing");
    buffer_delete(_junk);
    chiptune_free(_m);
}

function ct_broken()
{
    var _junk = buffer_create(4096, buffer_fixed, 1);
    for (var _i = 0; _i < 4096; _i++) buffer_poke(_junk, _i, buffer_u8, (_i * 73 + 11) & 255);
    ct_same(chiptune_load_buffer(_junk), 0, "junk is refused");
    ct_ok(chiptune_last_error() != "", "with a reason");
    ct_same(chiptune_probe(_junk), "", "junk is no type");
    buffer_delete(_junk);
    ct_same(chiptune_load("chiptune_test/nothing_here.nsf"), 0, "a file that isn't there");
    // half a .vgz
    var _b = ct_load_bytes("ct_theme_sms.vgz");
    ct_same(chiptune_load_buffer(_b, 0, buffer_get_size(_b) div 2), 0, "half a .vgz is refused");
    ct_ok(string_pos("broken", chiptune_last_error()) > 0, "it says broken: " + chiptune_last_error());
    buffer_delete(_b);
    // an .nsfe whose DATA chunk has lost its name: libgme 0.6.6 would crash on it
    _b = ct_load_bytes("ct_theme.nsfe");
    var _at = 4, _hit = false;
    while (_at + 8 <= buffer_get_size(_b))
    {
        var _size = buffer_peek(_b, _at, buffer_u32);
        if (buffer_peek(_b, _at + 4, buffer_u32) == 0x41544144) // "DATA"
        {
            buffer_poke(_b, _at + 5, buffer_u8, ord("x"));
            _hit = true;
            break;
        }
        _at += 8 + _size;
    }
    ct_ok(_hit, "found DATA");
    ct_same(chiptune_load_buffer(_b), 0, "an .nsfe without music data is refused");
    buffer_delete(_b);
    // every file damaged in a few places, many times: refused or plays, never a crash
    var _files = ct_files(), _opened = 0;
    for (var _f = 0; _f < array_length(_files); _f++)
    {
        var _orig = ct_load_bytes(_files[_f][0]), _n = buffer_get_size(_orig);
        for (var _k = 0; _k < 12; _k++)
        {
            var _d = buffer_create(_n, buffer_fixed, 1);
            buffer_copy(_orig, 0, _n, _d, 0);
            for (var _j = 0; _j < 8; _j++) buffer_poke(_d, (_k * 7919 + _j * 104729 + _f * 31) mod _n, buffer_u8, (_k * 13 + _j * 101) & 255);
            var _m = chiptune_load_buffer(_d, 0, _k == 11 ? _n div 3 : _n);
            buffer_delete(_d);
            if (_m == 0) continue;
            _opened++;
            var _r = ct_render(_m, 0.25);
            ct_drop(_r);
            chiptune_free(_m);
        }
        buffer_delete(_orig);
    }
    ct_ok(true, $"132 damaged files: no crash ({_opened} played)");
}

function ct_wrong()
{
    ct_ok(!chiptune_exists(12345), "no music 12345");
    var _b = buffer_create(64, buffer_fixed, 1);
    ct_code(chiptune_render(12345, _b, 0, 4), ChiptuneError.NoMusic, "render without music");
    ct_code(chiptune_start_track(12345, 0), ChiptuneError.NoMusic, "start without music");
    ct_ok(!chiptune_free(12345), "free without music");
    var _m = ct_open("ct_theme.gbs");
    ct_code(chiptune_render(_m, _b, 0, 100), ChiptuneError.InvalidArgument, "render past the buffer's end");
    ct_code(chiptune_render(_m, _b, -4, 1), ChiptuneError.InvalidArgument, "render at offset -4");
    ct_same(chiptune_voice_name(_m, 99), "", "no voice 99");
    ct_code(chiptune_voice_mute(_m, 99, true), ChiptuneError.InvalidArgument, "mute voice 99");
    ct_code(chiptune_start_track(_m, -1), ChiptuneError.InvalidArgument, "track -1");
    ct_code(chiptune_set_fade(_m, 1, -2), ChiptuneError.InvalidArgument, "a fade of -2 s is refused");
    buffer_delete(_b);
    chiptune_free(_m);
}

function ct_tools()
{
    ct_same(chiptune_time_text(185), "3:05", "time text");
    var _m = ct_open("ct_theme.nsfe");
    // made after another one was freed: in browsers every second one was silent (see tools/web/bridge.js)
    for (var _i = 0; _i < 6; _i++)
    {
        var _again = chiptune_track_sound(_m, 1, 20);
        ct_ok(_again != undefined && audio_exists(_again.sound), $"sound {_i + 1} after a freed one: {_again == undefined ? -1 : _again.sound}");
        if (_again != undefined) _again.destroy();
    }
    var _snd = chiptune_track_sound(_m, 1, 20);
    ct_ok(_snd != undefined && _snd.seconds > 0.5 && _snd.seconds < 12, "the jingle as a sound");
    if (_snd != undefined)
    {
        ct_ok(audio_exists(_snd.sound), "a GameMaker sound");
        _snd.destroy();
    }
    chiptune_start_track(_m, 1);
    var _secs = chiptune_track_wav(_m, "gmchiptune_test.wav", 20);
    ct_ok(_secs > 0.5 && file_exists("gmchiptune_test.wav"), $"a .wav of {_secs} s");
    var _w = buffer_load("gmchiptune_test.wav");
    ct_ok(_w >= 0 && buffer_get_size(_w) == 44 + round(_secs * 44100) * 4, "its size");
    if (_w >= 0) buffer_delete(_w);
    file_delete("gmchiptune_test.wav");
    chiptune_free(_m);
}

function ct_player()
{
    var _m = ct_open("ct_theme.nsfe");
    var _p = new ChiptunePlayer(_m, { track: 1, gain: 0.8 });
    global.ct_state.shared.player = _p;
    ct_same(chiptune_get_track(_m), 1, "the player starts track 1");
    ct_same(chiptune_get_option(_m, ChiptuneOption.SampleRate), chiptune_preferred_rate(), "at the device's rate");
    _p.play();
    ct_ok(_p.is_playing(), "plays");
    global.ct_state.shared.started = current_time;
    // the jingle ends by itself
    ct_until(function() { return !global.ct_state.shared.player.is_playing(); });
    ct_then(function()
    {
        var _p = global.ct_state.shared.player, _took = (current_time - global.ct_state.shared.started) / 1000;
        ct_ok(_took > 1 && _took < 15, $"the jingle played to its end in {_took} s");
        ct_ok(chiptune_get_state(_p.music).ended, "its end was heard");
        ct_ok(_p.gaps <= 2, $"gaps: {_p.gaps}");
        // the theme, round and round
        _p.start_track(0);
        chiptune_set_option(_p.music, ChiptuneOption.Loop, 1);
        _p.play();
        global.ct_state.shared.started = current_time;
        global.ct_state.shared.played = current_time;
        // A busy or slow browser can make no frame for a second or more (headless Edge, 2026-12-31). A fixed 1.5 s from play()
        // then failed both ways: a long frame before the sound could start read 0 s, one at the end of the 1.5 s read 2.6 s.
        // So: wait (at most 5 s) until it is heard, give it 1.5 s, and compare where it is with the time that really passed since
        // play(). It counts what was heard, so it can't be ahead of that; a sound that never starts fails as before
        ct_until(function() { var _s = global.ct_state.shared; return _s.player.position() > 0 || current_time - _s.started > 5000; });
    });
    ct_then(function()
    {
        global.ct_state.shared.started = current_time;
        ct_until(function() { return current_time - global.ct_state.shared.started > 1500; });
    });
    ct_then(function()
    {
        var _p = global.ct_state.shared.player;
        ct_ok(_p.is_playing(), "the theme plays");
        var _at = _p.position(), _since = (current_time - global.ct_state.shared.played) / 1000;
        ct_ok(_at > 0.5 && _at < _since + 0.25, $"heard at {_at} s, {_since} s after play");
        ct_near(_p.seek(8), 8, 0.05, "the player seeks");
        _p.pause();
        ct_ok(_p.is_paused() && !_p.is_playing(), "paused");
        global.ct_state.shared.started = current_time;
        ct_until(function() { return current_time - global.ct_state.shared.started > 300; });
    });
    ct_then(function()
    {
        var _p = global.ct_state.shared.player;
        _p.play();
        ct_ok(_p.is_playing(), "plays again");
        _p.fade_out(0.4);
        global.ct_state.shared.started = current_time;
        ct_until(function() { return !global.ct_state.shared.player.is_playing(); });
    });
    ct_then(function()
    {
        var _p = global.ct_state.shared.player, _took = (current_time - global.ct_state.shared.started) / 1000;
        ct_ok(_took < 3, $"faded out and stopped in {_took} s");
        _p.destroy();
        global.ct_state.shared.player = undefined;
        ct_same(chiptune_count(), 0, "destroy frees the music");
    });
}

/// How long it takes to work out one second of music at 48000 Hz: 5 runs of 10 seconds each, the middle one. One file per step
function ct_speed()
{
    var _files = [["ct_theme.nsf", "NES"], ["ct_theme.gbs", "Game Boy"], ["ct_theme.spc", "Super Nintendo"], ["ct_theme.vgm", "Mega Drive FM"]];
    for (var _i = 0; _i < array_length(_files); _i++)
    {
        ct_then(method({ f: _files[_i] }, function()
        {
            var _m = ct_open(f[0], 48000);
            if (_m == 0) return;
            chiptune_set_option(_m, ChiptuneOption.Loop, 1);
            var _times = [];
            var _frames = 0;
            for (var _run = 0; _run < 5; _run++)
            {
                chiptune_start_track(_m, 0);
                var _t0 = get_timer();
                var _r = ct_render(_m, 10, 4800);
                array_push(_times, (get_timer() - _t0) / 10000); // microseconds for 10 s -> milliseconds for 1 s
                _frames = _r.frames;
                ct_drop(_r);
            }
            array_sort(_times, true);
            ct_same(_frames, 480000, f[0] + " 10 seconds for the speed test");
            ct_log($"speed {f[1]}: {string_format(_times[2], 1, 2)} ms per second of music ({f[0]}, 48000 Hz)");
            chiptune_free(_m);
        }));
    }
}

function ct_shutdown()
{
    ct_open("ct_theme.ay");
    ct_open("ct_theme.sap");
    ct_same(chiptune_count(), 2, "two open");
    chiptune_shutdown();
    ct_same(chiptune_count(), 0, "shutdown frees all");
}
