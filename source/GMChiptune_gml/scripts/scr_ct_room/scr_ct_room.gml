// The page "One tune, four chips": the same tune on the sound chips of four consoles. Every voice of the chip is a creature on the television,
// with its own wave. For that the music is loaded once more for each voice, with chiptune_solo, and rendered as far as what is heard.
// The room is the shader shd_ct_room.

#macro ROOM_TV_W 320
#macro ROOM_TV_H 240
#macro ROOM_RATE 44100

/// The widest picture that this graphics card draws in less than 26 ms
function ct_best_width(_sizes, _draw)
{
    surface_getpixel(_draw(320), 2, 2);             // the first picture also makes the shader ready
    var _t0 = get_timer(), _s = -1;
    repeat (4) _s = _draw(480);
    surface_getpixel(_s, 2, 2);
    var _ms = (get_timer() - _t0) / 4000, _best = _sizes[0];
    for (var _i = 1; _i < array_length(_sizes); _i++) if (_ms * sqr(_sizes[_i] / 480) < 26) _best = _sizes[_i];
    return _best;
}

/// A box on whole pixels. draw_rectangle leaves out the last pixel on some systems, a sprite does not
function ct_pixels(_x, _y, _w, _h, _color)
{
    static _dot = -1;
    if (!sprite_exists(_dot))
    {
        var _s = surface_create(1, 1);
        surface_set_target(_s);
        draw_clear(c_white);
        surface_reset_target();
        _dot = sprite_create_from_surface(_s, 0, 0, 1, 1, false, false, 0, 0);
        surface_free(_s);
    }
    draw_sprite_ext(_dot, 0, _x, _y, _w, _h, 0, _color, 1);
}

/// Every voice goes on as far as that frame of what is heard. One more chip for each voice is much work (on a slow computer more than it can do
/// in time), and in a browser the music stops while it is done. So it gets 20 ms of a frame, in a browser 10: when that is not enough, the
/// voices are shown late, and the music and the picture go on. A film (no player) waits for all of them
function ct_follow_all(_voices, _player, _frame)
{
    static _first = 0;
    var _n = array_length(_voices);
    if (_n == 0) return;
    if (_player == undefined)
    {
        for (var _i = 0; _i < _n; _i++) _voices[_i].follow(_frame);
        return;
    }
    // counted on over the end of the tune: going back to its start would mean to seek, and that takes seconds
    var _c = _voices[0];
    if (_frame < _c.last) _c.before += _c.last - _frame;
    _c.last = _frame;
    _frame += _c.before;
    var _began = get_timer(), _long = os_browser == browser_not_a_browser ? 20000 : 10000;
    for (var _i = 0; _i < _n && get_timer() - _began < _long; _i++)
    {
        _first = (_first + 1) mod _n;
        var _v = _voices[_first];
        if (_v.at < _frame) _v.follow(min(_frame, _v.at + 4096));
    }
}

/// One voice of the chip alone: its wave and how loud it is
function CtVoice(_path, _index) constructor
{
    music = chiptune_load(_path);
    index = _index;
    name = chiptune_voice_name(music, _index);
    loud = 0;           // 0..1
    hop = 0;            // of its creature
    on = true;
    most = 0.002;       // the loudest so far
    at = 0;             // frames
    last = 0;           // where the tune was, and the frames of its earlier rounds (only the first voice counts them)
    before = 0;
    piece = buffer_create(2048 * 4, buffer_fixed, 4);
    wave = array_create(700, 0);
    chiptune_set_option(music, ChiptuneOption.SampleRate, ROOM_RATE);
    chiptune_set_option(music, ChiptuneOption.Loop, 1);
    chiptune_solo(music, [_index]);

    /// Renders as far as that frame of the track
    static follow = function(_frame)
    {
        if (_frame < at) { chiptune_start_track(music, chiptune_get_track(music)); at = 0; }
        if (_frame - at > ROOM_RATE) { chiptune_seek(music, _frame / ROOM_RATE); at = _frame; }
        while (at < _frame)
        {
            var _n = min(1024, _frame - at);
            chiptune_render(music, piece, 0, _n);
            at += _n;
            var _sum = 0, _have = array_length(wave);
            var _new = array_create(_n);
            for (var _i = 0; _i < _n; _i++)
            {
                var _v = (buffer_peek(piece, _i * 4, buffer_s16) + buffer_peek(piece, _i * 4 + 2, buffer_s16)) / 65536;
                _new[_i] = _v;
                _sum += abs(_v);
            }
            if (_n >= _have) array_copy(wave, 0, _new, _n - _have, _have);
            else
            {
                array_copy(wave, 0, wave, _n, _have - _n);
                array_copy(wave, _have - _n, _new, 0, _n);
            }
            most = max(most, _sum / _n);
            loud = max(_sum / _n / most, loud * 0.86);
        }
    };
    static free = function() { chiptune_free(music); buffer_delete(piece); };
}

function DemoRoomPage() constructor
{
    title = "";
    systems = [
        { file: "room.nsf", gain: 0.7, name: "NES", about: "1983: two pulse waves, a triangle, noise and samples" },
        { file: "room.gbs", gain: 0.72, name: "Game Boy", about: "1989: two pulse waves, one drawn wave, noise" },
        { file: "room.vgm", gain: 1.15, name: "Mega Drive", about: "1988: six voices of FM, squares and noise" },
        { file: "room.spc", gain: 0.43, name: "Super Nintendo", about: "1990: eight voices, each plays a sample" }];
    system = -1;
    voices = [];
    music = 0;
    player = undefined;
    clock = 0;
    noise = 0;                      // on the picture, when the cartridge changes
    canvas = -1;
    tv = -1;
    wide = 0;
    film = obj_ct_app.film;
    reel = obj_ct_app.reel;         // a clip of it: scr_ct_scenes
    frame = 0;                      // of the film
    sound = -1;                     // of the film
    written = 0;

    // a frog, a chick, a bell and a mouse: half of each, the other half is its mirror. a body, b its shadow
    static shapes = [
        [".aaa..", "aa.aaa", "aa.aaa", "aaaaaa", "aaaaaa", "aabbbb", "aaaaaa", ".aaaaa", "aaaaaa", "aaa..a"],
        [".....a", "...aaa", "..aaaa", "..aa.a", "..aaab", "aaaaaa", ".aaaaa", "..aaaa", "...aaa", "...a.."],
        ["....aa", "....aa", ".....a", "..aaaa", ".aaaaa", "aaa.aa", "aaaaaa", "aaabbb", ".aaaaa", "..aa.."],
        [".aa...", ".aaa..", "..aaaa", "..aaaa", "..a.aa", "..aaaa", "a.aaab", "aaaaaa", "..aaaa", "..a..a"]];
    creatures = [];
    ct_pixels(-9, -9, 1, 1, c_white);     // makes its sprite now, not while a surface is the target
    for (var _k = 0; _k < array_length(shapes); _k++)
    {
        var _s = surface_create(12, 10);
        surface_set_target(_s);
        draw_clear_alpha(c_black, 0);
        for (var _y = 0; _y < 10; _y++) for (var _x = 0; _x < 12; _x++)
        {
            var _c = string_char_at(shapes[_k][_y], 1 + min(_x, 11 - _x));
            if (_c != ".") ct_pixels(_x, _y, 1, 1, _c == "a" ? c_white : c_gray);
        }
        surface_reset_target();
        array_push(creatures, sprite_create_from_surface(_s, 0, 0, 12, 10, false, false, 6, 10));
        surface_free(_s);
    }

    static path = function() { return "chiptune_room/" + systems[system].file; };
    static insert = function(_system)
    {
        clean_music();
        system = _system;
        noise = 1;
        music = chiptune_load(path());
        chiptune_set_option(music, ChiptuneOption.Loop, 1);
        chiptune_set_option(music, ChiptuneOption.Gain, systems[system].gain);     // all four sound equally loud
        for (var _i = 0; _i < chiptune_voice_count(music); _i++) array_push(voices, new CtVoice(path(), _i)); // the tune uses all of them
        if (reel != undefined && reel.nr == 0) noise = 0;
        if (film || reel != undefined) { chiptune_set_option(music, ChiptuneOption.SampleRate, ROOM_RATE); heard = 0; }
        else
        {
            player = new ChiptunePlayer(music, { loop: true, gain: 0.8 });
            player.play();
        }
    };
    static turn_voice = function(_i, _on)
    {
        voices[_i].on = _on;
        chiptune_voice_mute(music, voices[_i].index, !_on);
    };
    static clean_music = function()
    {
        for (var _i = 0; _i < array_length(voices); _i++) voices[_i].free();
        voices = [];
        if (player != undefined) player.destroy();
        else if (music > 0) chiptune_free(music);
        player = undefined;
        music = 0;
    };

    static step = function(_dt)
    {
        if (film) _dt = 1 / 30;
        if (reel != undefined) _dt = 1 / 60;
        if (system < 0) insert(reel != undefined && reel.name == "super" ? 3 : 0);
        clock += _dt;
        noise = max(0, noise - _dt * 2.6);
        var _frame = 0;
        if (reel != undefined)
        {
            reel_step();
            _frame = heard;
        }
        else if (film) { film_step(); _frame = heard; }
        else _frame = floor(player.position() * ROOM_RATE);
        ct_follow_all(voices, player, _frame);
        for (var _i = 0; _i < array_length(voices); _i++)
        {
            var _v = voices[_i];
            _v.hop += ((_v.on ? _v.loud : 0) - _v.hop) * min(1, _dt * 22);
        }
    };

    /// The film: the first chip gets its voices one by one, then the other three play it
    static film_step = function()
    {
        if (frame == 0)
        {
            sound = buffer_create(ROOM_RATE * 4 * 40, buffer_fixed, 4);
            for (var _i = 0; _i < array_length(voices); _i++) turn_voice(_i, _i == 0);
        }
        var _t = frame / 30, _want = _t < 10.5 ? 0 : (_t < 16.5 ? 1 : (_t < 22.5 ? 2 : 3));
        if (_want == 0) for (var _i = 1; _i < array_length(voices); _i++) if (!voices[_i].on && _t >= _i * 1.6) turn_voice(_i, true);
        if (_want != system) insert(_want);
        if (_t >= 29) { film_end(); return; }
        chiptune_render(music, sound, written, 1470);
        written += 1470 * 4;
        heard += 1470;
    };
    heard = 0;
    /// The clips: the voices of the first chip come one by one; the tune goes on while the cartridge changes; the last chip
    static reel_step = function()
    {
        var _t = reel.time(), _n = array_length(voices);
        switch (reel.name)
        {
            case "voices":
                for (var _i = 0; _i < _n; _i++) if (voices[_i].on != (_t >= _i * 1.6)) turn_voice(_i, _t >= _i * 1.6);
                if (_t >= 9.6) reel.finish();
                break;
            case "four":
                // each chip plays the next two bars of the tune
                var _want = min(3, floor(_t / 2.4));
                if (_want != system)
                {
                    insert(_want);
                    chiptune_seek(music, _t);
                    heard = round(_t * ROOM_RATE);
                }
                if (_t >= 9.6) reel.finish();
                break;
            default:
                if (_t >= 8) reel.finish();
        }
        reel.take(music);
        heard += ROOM_RATE div 60;
    };
    static film_end = function()
    {
        var _b = buffer_create(44 + written, buffer_fixed, 1), _u = buffer_u32;
        buffer_write(_b, buffer_text, "RIFF"); buffer_write(_b, _u, 36 + written);
        buffer_write(_b, buffer_text, "WAVEfmt "); buffer_write(_b, _u, 16);
        buffer_write(_b, buffer_u16, 1); buffer_write(_b, buffer_u16, 2);
        buffer_write(_b, _u, ROOM_RATE); buffer_write(_b, _u, ROOM_RATE * 4);
        buffer_write(_b, buffer_u16, 4); buffer_write(_b, buffer_u16, 16);
        buffer_write(_b, buffer_text, "data"); buffer_write(_b, _u, written);
        // not buffer_copy: GameMaker doesn't know how much an extension has written into a buffer
        buffer_seek(sound, buffer_seek_start, 0);
        for (var _i = 0; _i < written; _i += 4) buffer_write(_b, _u, buffer_read(sound, _u));
        buffer_save(_b, "show/sound.wav");
        game_end();
    };

    static colors = function(_i)
    {
        static _nes = [ #fc5454, #54d8fc, #fcc040, #b8f818, #f878f8, #fc9838, #a4a4fc, #ffffff];
        static _boy = [ #c4e070, #8cb82c, #e0f8a0, #a8cc48];
        static _mega = [ #ff4070, #30e0ff, #ffd030, #60ff70, #c070ff, #ff9040, #60a0ff, #ffffff];
        static _super = [ #ff7868, #58c8f0, #ffd878, #88e088, #d098f8, #ffa860, #80a8f8, #f8f8f0];
        switch (system)
        {
            case 0: return _nes[_i mod 8];
            case 1: return _boy[_i mod 4];
            case 2: return _mega[_i mod 8];
        }
        return _super[_i mod 8];
    };

    /// The television's picture. Everything sits on whole pixels of its 320 x 240
    static draw_tv = function()
    {
        static _tops = [ #0c1c78, #20401c, #14082c, #183868], _downs = [ #3c60e0, #305c24, #c02868, #f0a078];
        static _hills = [ #1c3c9c, #28501f, #501454, #54508c], _grounds = [ #00a044, #6c9820, #2c2c94, #489048], _edges = [ #80d010, #a8cc48, #58a0f0, #a0d868];
        static _bands = [4, 2, 10, 24];
        if (!surface_exists(tv)) tv = surface_create(ROOM_TV_W, ROOM_TV_H);
        surface_set_target(tv);
        var _n = _bands[system], _t = clock, _i, _x, _y;
        for (_i = 0; _i < _n; _i++) ct_pixels(0, floor(_i * 176 / _n), ROOM_TV_W, ceil(176 / _n) + 1, merge_color(_tops[system], _downs[system], _i / (_n - 1)));
        for (_i = 0; _i < 26; _i++)
        {
            _x = (_i * 71 + 1000 - floor(_t * (4 + _i mod 3 * 3))) mod ROOM_TV_W;
            _y = 6 + (_i * 37) mod 84;
            if ((_i + floor(_t * 2)) mod 5 > 0) ct_pixels(_x, _y, 2, 2, system == 1 ? #8cb82c : c_white);
        }
        // hills go by
        for (_x = 0; _x < ROOM_TV_W; _x += 4)
        {
            var _w = (_x + floor(_t * 5) * 4) / 4;
            _y = 128 + round((sin(_w * 0.11) * 14 + sin(_w * 0.05 + 2) * 16) / 4) * 4;
            ct_pixels(_x, _y, 4, 200 - _y, _hills[system]);
        }
        ct_pixels(0, 196, ROOM_TV_W, 44, _grounds[system]);
        ct_pixels(0, 196, ROOM_TV_W, 4, _edges[system]);
        for (_x = -((floor(_t * 14) * 2) mod 32); _x < ROOM_TV_W; _x += 32)
        {
            ct_pixels(_x, 206, 14, 2, merge_color(_grounds[system], c_black, 0.35));
            ct_pixels(_x + 16, 218, 14, 2, merge_color(_grounds[system], c_black, 0.35));
        }
        // a creature for each voice, its wave above it
        _n = array_length(voices);
        var _each = ROOM_TV_W div max(_n, 4), _x0 = (ROOM_TV_W - _each * _n) div 2;
        for (_i = 0; _i < _n; _i++)
        {
            var _v = voices[_i], _c = colors(_i), _cx = _x0 + _each * _i + _each div 2, _half = _each div 2 - 3;
            var _size = _each >= 60 ? 4 : 3, _up = round(_v.hop * 34 / 2) * 2;
            if (!_v.on) _c = merge_color(_c, _hills[system], 0.8);
            ct_pixels(_cx - _half, 26, _half * 2, 74, merge_color(_tops[system], c_black, 0.55));
            ct_pixels(_cx - _half, 24, _half * 2, 2, _c);
            ct_pixels(_cx - _half, 100, _half * 2, 2, _c);
            if (_v.on)
            {
                // starts where the wave goes up through zero: then it stands still
                var _from = 0, _w = _v.wave, _gain = 30 / (_v.most * 2.6);
                for (var _k = 1; _k < 360; _k++) if (_w[_k - 1] < 0 && _w[_k] >= 0) { _from = _k; break; }
                var _was = 63 - clamp(round(_w[_from] * _gain), -34, 34);
                for (var _k = 0; _k < _half * 2; _k++)
                {
                    _y = 63 - clamp(round(_w[min(_from + _k * 5, 699)] * _gain), -34, 34);
                    ct_pixels(_cx - _half + _k, min(_y, _was), 1, abs(_y - _was) + 2, _c);
                    _was = _y;
                }
            }
            ct_pixels(_cx - _size * 5 + _up div 6, 198, _size * 10 - _up div 3, 3, merge_color(_grounds[system], c_black, 0.4));
            draw_sprite_ext(creatures[_i mod array_length(creatures)], 0, _cx, 198 - _up, _size, _size, 0, _c, 1);
        }
        surface_reset_target();
    };

    static picture = function(_pixels)
    {
        draw_tv();
        if (surface_exists(canvas) && surface_get_width(canvas) != _pixels) surface_free(canvas);
        var _h = round(_pixels * 9 / 16), _t = clock, _sh = shd_ct_room;
        if (!surface_exists(canvas)) canvas = surface_create(_pixels, _h);
        var _set = function(_name, _a, _b, _c, _d) { shader_set_uniform_f(shader_get_uniform(shd_ct_room, _name), _a, _b, _c, _d); };
        var _led = array_create(8, 0), _r = 0.10, _g = 0.10, _b = 0.14, _i;
        for (_i = 0; _i < array_length(voices); _i++)
        {
            var _l = voices[_i].hop, _c = colors(_i);
            _led[_i] = _l;
            _r += color_get_red(_c) / 255 * _l * 0.26;
            _g += color_get_green(_c) / 255 * _l * 0.26;
            _b += color_get_blue(_c) / 255 * _l * 0.26;
        }
        surface_set_target(canvas);
        shader_set(_sh);
        texture_set_stage(shader_get_sampler_index(_sh, "u_tv"), surface_get_texture(tv));
        gpu_set_tex_filter_ext(shader_get_sampler_index(_sh, "u_tv"), true);
        _set("u_view", 16 / 9, _t, 2.34, system);
        var _eye = [0.10 + 0.45 * sin(_t * 0.21), 0.55 + 0.12 * sin(_t * 0.17), 6.6 - 0.35 * sin(_t * 0.12)], _at = [0.06 * sin(_t * 0.2), 0.02, 0];
        if (reel != undefined)
        {
            var _k = ct_ease(_t / 7.5);
            if (reel.name == "voices") { _eye = [lerp(-1.9, 0.35, _k), lerp(0.25, 0.62, _k), lerp(3.1, 6.4, _k)]; _at = [lerp(-0.95, 0, _k), lerp(0.10, 0.02, _k), 0]; }
            else if (reel.name == "four") { _eye = [lerp(2.9, 0.4, _k), lerp(0.35, 0.60, _k), lerp(4.6, 6.3, _k)]; _at = [lerp(1.5, 0.05, _k), lerp(-0.45, 0.02, _k), 0.2]; }
            else { _eye = [lerp(1.5, -2.3, _k), lerp(0.55, 0.15, _k), lerp(4.9, 3.5, _k)]; _at = [lerp(0.1, -0.85, _k), 0.02, 0]; }
        }
        shader_set_uniform_f(shader_get_uniform(_sh, "u_eye"), _eye[0], _eye[1], _eye[2]);
        shader_set_uniform_f(shader_get_uniform(_sh, "u_at"), _at[0], _at[1], _at[2]);
        _set("u_glow", _r, _g, _b, noise);
        _set("u_led1", _led[0], _led[1], _led[2], _led[3]);
        _set("u_led2", _led[4], _led[5], _led[6], _led[7]);
        gpu_set_blendenable(false);
        draw_primitive_begin_texture(pr_trianglestrip, -1);
        draw_vertex_texture(0, 0, 0, 0);
        draw_vertex_texture(_pixels, 0, 1, 0);
        draw_vertex_texture(0, _h, 0, 1);
        draw_vertex_texture(_pixels, _h, 1, 1);
        draw_primitive_end();
        gpu_set_blendenable(true);
        shader_reset();
        surface_reset_target();
        return canvas;
    };

    static draw = function()
    {
        if (system < 0) return;
        if (wide == 0 && reel != undefined) wide = 1920;
        if (wide == 0) wide = film ? 1280 : ct_best_width([360, 480, 640, 800, 960, 1280], method(self, function(_p) { return picture(_p); }));
        picture(wide);
        gpu_set_tex_filter(true);
        draw_surface_stretched(canvas, 0, 0, DEMO_W, DEMO_H);
        gpu_set_tex_filter(false);
        if (reel != undefined) { reel.keep(canvas); return; }
        var _s = systems[system];
        draw_set_alpha(0.6);
        demo_round(24, film ? 24 : 72, 560, 84, #0a0c14, 14);
        draw_set_alpha(1);
        demo_text(44, film ? 30 : 78, _s.name, c_white, 36);
        demo_text(44, film ? 74 : 122, _s.about, DEMO_SOFT, 20);
        if (film)
        {
            screen_save("show/" + string_replace_all(string_format(frame, 4, 0), " ", "0") + ".png");
            frame++;
            return;
        }
        for (var _i = 0; _i < 4; _i++)
        {
            if (demo_button(600 + _i * 166, 10, 158, 44, systems[_i].name, _i == system, 19) && _i != system) { insert(_i); return; }
        }
        // the voices: click to mute
        var _n = array_length(voices), _w = min(210, 1232 / max(_n, 1));
        for (var _i = 0; _i < _n; _i++)
        {
            var _x = 640 - _w * _n / 2 + _i * _w;
            if (demo_button(_x, 664, _w - 8, 42, voices[_i].name, voices[_i].on, 18)) turn_voice(_i, !voices[_i].on);
        }
    };
    static clean = function()
    {
        clean_music();
        for (var _i = 0; _i < array_length(creatures); _i++) sprite_delete(creatures[_i]);
        if (surface_exists(canvas)) surface_free(canvas);
        if (surface_exists(tv)) surface_free(tv);
    };
}
