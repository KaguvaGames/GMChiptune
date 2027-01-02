// The page "Waves": the waves of all the voices, side by side, fly off to the horizon. What you see is the sound of each voice at that moment.

#macro WAVES_W 256
#macro WAVES_H 128

function DemoWavesPage() constructor
{
    title = "";
    reel = obj_ct_app.reel;
    static songs = [
        { file: "night.spc", gain: 0.43, name: "Super Nintendo" },
        { file: "night.gbs", gain: 0.72, name: "Game Boy" },
        { file: "hero.nsf", gain: 0.7, name: "NES" }];
    song = -1;
    show = undefined;
    glow = new CtGlow();
    rows = buffer_create(WAVES_W * WAVES_H * 4, buffer_fixed, 1);
    sheet = -1;
    canvas = -1;
    row = 0;
    part = 0;           // how far the newest row has moved
    clock = 0;
    wide = 0;
    beat = 0;
    low = 0;

    static colors = function(_i)
    {
        static _list = [ #ff3c78, #30d0ff, #ffc830, #50f0a0, #c878ff, #ff8040, #6090ff, #f8f0ff];
        return _list[_i mod 8];
    };
    static take = function(_song)
    {
        if (show != undefined) show.free();
        song = _song;
        show = new CtShow(songs[_song].file, songs[_song].gain);
        buffer_fill(rows, 0, buffer_u32, 0x80000000, WAVES_W * WAVES_H * 4);
    };
    static add_row = function()
    {
        row = (row + 1) mod WAVES_H;
        var _n = array_length(show.voices), _each = WAVES_W / _n, _to = row * WAVES_W * 4;
        for (var _i = 0; _i < _n; _i++)
        {
            var _v = show.voices[_i], _c = colors(_i), _l = _v.on ? 0.16 + 0.84 * _v.hop : 0.08, _w = _v.wave, _from = show.begin_of(_v), _gain = _v.on ? 0.48 * show.tall(_v) : 0;
            var _a = round(_i * _each), _b = round((_i + 1) * _each), _color = (floor(color_get_red(_c) * _l)) | (floor(color_get_green(_c) * _l) << 8) | (floor(color_get_blue(_c) * _l) << 16);
            for (var _k = _a; _k < _b; _k++)
            {
                // flat at both ends, so that the voices are like islands side by side
                var _u = (_k - _a) / (_b - _a), _edge = clamp(min(_u, 1 - _u) * 7, 0, 1), _h = clamp(0.5 + _w[min(_from + floor(_u * 420), 699)] * _gain * _edge, 0, 1);
                buffer_poke(rows, _to + _k * 4, buffer_u32, _color | (round(_h * 255) << 24));
            }
        }
    };
    static step = function(_dt)
    {
        if (reel != undefined) _dt = 1 / 60;
        if (song < 0)
        {
            take(0);
            if (reel != undefined)
            {
                // the clip begins when the waves have reached the horizon
                reel.quiet = true;
                repeat (150) advance(1 / 60);
                reel.quiet = false;
            }
        }
        advance(_dt);
    };
    static advance = function(_dt)
    {
        if (reel != undefined)
        {
            // the voices come in one after the other
            var _t = reel.time(), _n = array_length(show.voices);
            static _order = [1, 2, 6, 7, 0, 4, 5, 3];
            for (var _i = 0; _i < _n; _i++) show.turn_voice(_order[_i], _t >= (_i - 2) * 0.88);
            if (_t >= 9.7) reel.finish();
        }
        clock += _dt;
        show.step(_dt);
        part += _dt * 30;
        while (part >= 1) { part--; add_row(); }
        var _n = array_length(show.voices), _d = show.voices[_n - 1].hop;
        if (_n > 6) _d = max(_d, show.voices[6].hop);
        beat += (_d - beat) * min(1, _dt * 18);
        low += (show.voices[min(1, _n - 1)].hop - low) * min(1, _dt * 10);
    };
    static picture = function(_pixels)
    {
        if (!surface_exists(sheet)) sheet = surface_create(WAVES_W, WAVES_H);
        buffer_set_surface(rows, sheet, 0);
        if (surface_exists(canvas) && surface_get_width(canvas) != _pixels) surface_free(canvas);
        var _h = round(_pixels * 9 / 16), _sh = shd_ct_waves, _t = clock;
        if (!surface_exists(canvas)) canvas = surface_create(_pixels, _h);
        surface_set_target(canvas);
        shader_set(_sh);
        var _map = shader_get_sampler_index(_sh, "u_rows");
        texture_set_stage(_map, surface_get_texture(sheet));
        gpu_set_tex_filter_ext(_map, true);
        gpu_set_tex_repeat_ext(_map, false);
        shader_set_uniform_f(shader_get_uniform(_sh, "u_view"), 16 / 9, _t, part, row);
        shader_set_uniform_f(shader_get_uniform(_sh, "u_eye"), 1.25 * sin(_t * 0.42 - 1.2), 0.50 + 0.20 * sin(_t * 0.31 + 0.6), 0);
        shader_set_uniform_f(shader_get_uniform(_sh, "u_look"), 0.20 * sin(_t * 0.42 - 1.2), -0.045 - 0.035 * sin(_t * 0.31 + 0.6), 0.022 * sin(_t * 0.42));
        shader_set_uniform_f(shader_get_uniform(_sh, "u_beat"), beat, low, 1.10, 0);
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
        return glow.add(canvas, 0.9, 0.7, _t);
    };
    static draw = function()
    {
        if (song < 0) return;
        if (wide == 0) wide = reel != undefined ? 1920 : ct_best_width([360, 480, 640, 960, 1280], method(self, function(_p) { return picture(_p); }));
        var _p = picture(wide);
        gpu_set_tex_filter(true);
        draw_surface_stretched(_p, 0, 0, DEMO_W, DEMO_H);
        gpu_set_tex_filter(false);
        if (reel != undefined) { reel.keep(_p); return; }
        for (var _i = 0; _i < 3; _i++) if (demo_button(600 + _i * 166, 10, 158, 44, songs[_i].name, _i == song, 19) && _i != song) { take(_i); return; }
        for (var _i = 0; _i < array_length(show.voices); _i++) if (keyboard_check_pressed(ord("1") + _i)) show.turn_voice(_i, !show.voices[_i].on);
        show.buttons();
    };
    static clean = function()
    {
        if (show != undefined) show.free();
        glow.free();
        buffer_delete(rows);
        if (surface_exists(sheet)) surface_free(sheet);
        if (surface_exists(canvas)) surface_free(canvas);
    };
}
