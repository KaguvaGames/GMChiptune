// The demo's pages: the player, and the self-test. Each page has step(dt), draw() and clean().

/// The player: every test file, its tracks and titles, seeking, tempo, loop, fade, and the voices of the chip
function DemoPlayerPage() constructor
{
    title = "Player";
    files = ct_files();
    file = 0;
    music = 0;
    player = undefined;
    tempo = 1;
    gain = 0.8;
    loop = true;
    scope = array_create(256, 0);

    static open = function(_index)
    {
        if (player != undefined) player.destroy();
        file = _index;
        music = chiptune_load("chiptune_test/" + files[file][0], files[file][1] == "nsf");
        player = undefined;
        if (music == 0) return;
        chiptune_set_option(music, ChiptuneOption.Tempo, tempo);
        player = new ChiptunePlayer(music, { loop: loop, gain: gain });
        player.play();
    };
    open(0);

    static step = function(_dt)
    {
        if (player == undefined) return;
        player.gain = gain;
        // the newest piece in the queue, for the picture of the wave
        var _n = array_length(player.__pieces);
        if (_n > 0)
        {
            var _p = player.__pieces[_n - 1], _frames = _p.finish - _p.start;
            for (var _i = 0; _i < 256 && _i < _frames; _i++) scope[_i] = buffer_peek(_p.buffer, (_i * 2) * 2, buffer_s16) / 32768;
        }
    };

    static draw = function()
    {
        // the files
        for (var _i = 0; _i < array_length(files); _i++)
        {
            var _f = files[_i];
            if (demo_button(24, 76 + _i * 54, 300, 46, "." + _f[1] + "   " + _f[2], _i == file, 19)) open(_i);
        }
        if (player == undefined)
        {
            demo_text(360, 90, "Could not open it: " + chiptune_last_error(), DEMO_BAD, 22);
            return;
        }
        var _track = chiptune_get_track(music), _info = chiptune_get_info(music), _state = chiptune_get_state(music);
        var _x = 360, _y = 76;
        demo_round(_x, _y, 896, 196, DEMO_PANEL, 18);
        var _name = _info.song != "" ? _info.song : (_info.game != "" ? _info.game : files[file][0]);
        demo_text(_x + 24, _y + 14, _name, c_white, 34);
        demo_text(_x + 24, _y + 64, _info.system + (_info.author != "" ? "   by " + _info.author : "") + (_info.game != "" && _info.song != "" ? "   from " + _info.game : ""), DEMO_SOFT, 20);
        demo_text(_x + 24, _y + 96, $"Track {_track + 1} of {_info.tracks}", DEMO_TEXT, 22);
        if (demo_button(_x + 200, _y + 92, 44, 36, "<") && _track > 0) player.start_track(_track - 1);
        if (demo_button(_x + 252, _y + 92, 44, 36, ">") && _track + 1 < _info.tracks) player.start_track(_track + 1);
        var _length = loop ? -1 : _info.play_length + _info.fade_length;
        demo_text(_x + 872, _y + 96, chiptune_time_text(_state.seconds) + (_length > 0 ? " / " + chiptune_time_text(_length) : ""), DEMO_TEXT, 22, fa_right);
        // the place in the track: click to go there (the first minute)
        var _bar = 60;
        demo_round(_x + 24, _y + 146, 848, 10, DEMO_LINE, 6);
        demo_round(_x + 24, _y + 146, max(10, 848 * min(1, _state.seconds / _bar)), 10, DEMO_COOL, 6);
        if (mouse_check_button_pressed(mb_left) && demo_mouse_in(_x + 24, _y + 136, 848, 30) && !obj_ct_app.autotest)
            player.seek((device_mouse_x_to_gui(0) - _x - 24) / 848 * _bar);
        demo_text(_x + 24, _y + 162, "0:00", DEMO_SOFT, 16);
        demo_text(_x + 872, _y + 162, chiptune_time_text(_bar), DEMO_SOFT, 16, fa_right);

        // buttons
        _y = 290;
        if (demo_button(_x, _y, 150, 50, player.is_playing() ? "Pause" : "Play")) { if (player.is_playing()) player.pause(); else player.play(); }
        if (demo_button(_x + 160, _y, 150, 50, "Stop")) player.stop();
        if (demo_button(_x + 320, _y, 200, 50, loop ? "Loop: on" : "Loop: off", loop))
        {
            loop = !loop;
            chiptune_set_option(music, ChiptuneOption.Loop, loop ? 1 : 0);
        }
        if (demo_button(_x + 530, _y, 170, 50, "Fade out")) player.fade_out(2);
        if (demo_button(_x + 710, _y, 186, 50, "Fade in")) player.fade_in(2);

        // sliders
        _y = 360;
        var _t = demo_slider("tempo", _x, _y, 420, "Tempo", tempo, 0.5, 2);
        if (_t != tempo)
        {
            tempo = _t;
            chiptune_set_option(music, ChiptuneOption.Tempo, tempo);
        }
        gain = demo_slider("gain", _x + 476, _y, 420, "Volume", gain, 0, 1);

        // the voices of the chip
        _y = 440;
        var _n = chiptune_voice_count(music);
        demo_text(_x, _y, "Voices (click to mute)", DEMO_SOFT, 20);
        for (var _v = 0; _v < _n; _v++)
        {
            var _muted = chiptune_voice_is_muted(music, _v);
            var _bx = _x + (_v mod 4) * 226, _by = _y + 32 + (_v div 4) * 56;
            if (demo_button(_bx, _by, 216, 46, chiptune_voice_name(music, _v), !_muted, 19)) chiptune_voice_mute(music, _v, !_muted);
        }

        // the wave
        _y = 600;
        demo_round(_x, _y, 896, 100, DEMO_PANEL, 14);
        draw_set_color(DEMO_HOT);
        for (var _i = 1; _i < 256; _i++)
            draw_line_width(_x + 8 + (_i - 1) * 3.47, _y + 50 - scope[_i - 1] * 46, _x + 8 + _i * 3.47, _y + 50 - scope[_i] * 46, 2);
        draw_set_color(c_white);
    };

    static clean = function()
    {
        if (player != undefined) player.destroy();
        player = undefined;
    };
}

/// The self-test: scr_ct_tests
function DemoTestsPage() constructor
{
    title = "Self-test";
    ct_start();
    static step = function(_dt) { ct_step(); };
    static draw = function()
    {
        var _t = global.ct_state, _n = array_length(_t.lines), _most = 24;
        demo_text(24, 70, $"{_t.passed} passed, {_t.failed} failed{_t.done ? "" : ", testing " + _t.part}", _t.failed == 0 ? DEMO_GOOD : DEMO_BAD, 28);
        for (var _i = max(0, _n - _most); _i < _n; _i++) demo_text(24, 112 + (_i - max(0, _n - _most)) * 24, _t.lines[_i], DEMO_TEXT, 19);
    };
    static clean = function() { ct_stop(); };
}
