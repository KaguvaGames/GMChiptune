// The page "The concert": each voice of the sound chip is a musician on a stage, with its own lamp and its own wave on the wall behind it.

function DemoBandPage() constructor
{
    title = "";
    reel = obj_ct_app.reel;
    static songs = [
        { file: "night.vgm", gain: 1.15, name: "Mega Drive", sizes: 1.3, plays: ["guitar", "bass", "horn", "horn", "horn", "drums", "keys", "keys"],
          places: [[0, 0, 12], [-29, 0, 8], [29, 0, 8], [57, 0, 0], [-57, 0, 0], [0, 11, -19], [-36, 11, -19], [36, 11, -19]] },
        { file: "room.nsf", gain: 0.7, name: "NES", sizes: 1.4, plays: ["guitar", "keys", "bass", "drums", "drums"], places: [[-17, 0, 10], [-46, 0, 4], [17, 0, 10], [-17, 11, -19], [17, 11, -19]] },
        { file: "night.gbs", gain: 0.72, name: "Game Boy", sizes: 1.5, plays: ["guitar", "keys", "bass", "drums"], places: [[-20, 0, 12], [-50, 0, 2], [20, 0, 12], [0, 11, -19]] }];
    song = -1;
    show = undefined;
    stage = new CtStage();
    glow = new CtGlow();
    clock = 0;
    wide = 0;
    canvas = -1;
    wall = -1;
    tempo = 1;
    members = [];
    beat = 0;
    fans = [new CtCubes(12, 14, 8), new CtCubes(12, 14, 8)];
    for (var _i = 0; _i < 2; _i++)
    {
        fans[_i].put(2, 0, 2, 8, 9, 5, #ffffff, CUBE_TINT).put(3, 9, 3, 6, 1, 3, #ffffff, CUBE_TINT);
        if (_i == 1) fans[_i].put(0, 5, 3, 2, 8, 2, #ffffff, CUBE_TINT).put(10, 5, 3, 2, 8, 2, #ffffff, CUBE_TINT);
        fans[_i] = fans[_i].build();
    }
    // the floor, the wall of lamps, the box of each speaker, a beam of light
    floor_mesh = ct_flat([[-170, 0, -40], [170, 0, -40], [-170, 0, 46], [170, 0, 46]], [[1, 0], [1, 0], [1, 0], [1, 0]]);
    wall_mesh = ct_flat([[-105, 62, -40], [105, 62, -40], [-105, 3, -40], [105, 3, -40]], [[0, 0], [1, 0], [0, 1], [1, 1]], [0, 0, 1]);
    beam = ct_flat([[-2, 74, 20], [2, 74, 20], [-17, 0, 0], [17, 0, 0]], [[-1, 1], [1, 1], [-1, 0], [1, 0]], [0, 0, 1]);
    edge_mesh = ct_flat([[-170, 0, 46], [170, 0, 46], [-170, -12, 46], [170, -12, 46]], [[1, 0], [1, 0], [0.4, 0], [0.4, 0]], [0, 0, 1], 0);
    var _q = new CtCubes(1, 1, 1);
    cube = _q.put(0, 0, 0, 1, 1, 1, #ffffff, CUBE_TINT).build();
    var _b = new CtCubes(12, 22, 8);
    _b.put(0, 0, 0, 12, 22, 8, #2a2634).put(1, 1, 7, 10, 20, 1, #14121a);
    for (var _k = 0; _k < 2; _k++) _b.put(3, 3 + _k * 9, 7, 6, 7, 1, #35303f).put(2, 4 + _k * 9, 7, 8, 5, 1, #35303f).put(4, 5 + _k * 9, 7, 4, 3, 1, #0c0a10);
    box = _b.build();

    static colors = function(_i)
    {
        static _mega = [ #ff3c68, #28c8ff, #ffc428, #ffa030, #ff7840, #58f078, #b868ff, #ff68d8];
        static _nes = [ #ff5050, #40c8ff, #ffc030, #a0f020, #f870f0, #ff9838, #a4a4fc, #ffffff];
        static _boy = [ #c8e860, #98d040, #e4f898, #70c058];
        switch (song)
        {
            case 0: return _mega[_i mod 8];
            case 1: return _nes[_i mod 8];
        }
        return _boy[_i mod 4];
    };
    static take = function(_song)
    {
        leave();
        song = _song;
        var _s = songs[_song];
        show = new CtShow(_s.file, _s.gain);
        tempo = 1;
        var _n = array_length(show.voices);
        for (var _i = 0; _i < _n; _i++)
        {
            var _plays = _s.plays[_i], _at = _s.places[_i];
            array_push(members, { calm: ct_creature(_i, false, _plays), wild: ct_creature(_i, true, _plays), px: _at[0], py: _at[1], pz: _at[2], up: 0, plays: _plays });
        }
    };
    static leave = function()
    {
        if (show != undefined) show.free();
        show = undefined;
        for (var _i = 0; _i < array_length(members); _i++) { vertex_delete_buffer(members[_i].calm); vertex_delete_buffer(members[_i].wild); }
        members = [];
    };
    static step = function(_dt)
    {
        if (reel != undefined) _dt = 1 / 60;
        if (song < 0) take(reel != undefined && reel.name == "boy" ? 2 : 0);
        if (reel != undefined) script(reel.time());
        clock += _dt;
        show.step(_dt);
        var _drums = 0;
        for (var _i = 0; _i < array_length(members); _i++)
        {
            var _m = members[_i], _v = show.voices[_i];
            // a new note: up it goes
            _m.up = max(_m.up - _dt * 5, 0);
            if (_v.on && _v.loud > 0.5 && _v.loud > _v.hop + 0.12) _m.up = 1;
            if (_m.plays == "drums") _drums = max(_drums, _v.hop);
        }
        beat += (_drums - beat) * min(1, _dt * 20);
    };
    /// What happens in the film clips
    static script = function(_t)
    {
        var _n = array_length(members), _i;
        switch (reel.name)
        {
            case "solo":        // everybody, only drums and bass, everybody
                for (_i = 0; _i < _n; _i++) show.turn_voice(_i, _t < 2.64 || _t >= 7.04 || members[_i].plays == "drums" || members[_i].plays == "bass");
                if (_t >= 10.5) reel.finish();
                break;
            case "boy":         // slower and faster at the same pitch
                tempo = _t < 2.5 ? 1 : (_t < 5 ? lerp(1, 0.5, ct_ease((_t - 2.5) * 2)) : lerp(0.5, 2, ct_ease((_t - 5) / 2)));
                show.tempo(tempo);
                if (_t >= 10) reel.finish();
                break;
            default:
                if (_t >= 10.56) reel.finish();
        }
    };

    static draw_wall = function()
    {
        if (!surface_exists(wall)) wall = surface_create(512, 128);
        surface_set_target(wall);
        draw_clear(#03020a);
        var _n = array_length(members), _half = 256 / _n - 4;
        for (var _i = 0; _i < _n; _i++)
        {
            var _v = show.voices[_i], _x = (_i + 0.5) * 512 / _n, _c = colors(_i), _h = _v.hop;
            // how loud it is, in bars that come from the sides
            for (var _k = 0; _k < 16; _k++) ct_pixels(_x - _half, 124 - _k * 8, _half * 2, 6, merge_color(#08061a, _c, (_h * 16 > _k ? 0.34 : 0.05) * (1 - _k * 0.02)));
            if (!_v.on) continue;
            var _from = show.begin_of(_v), _w = _v.wave, _gain = 50 * show.tall(_v), _was = undefined;
            for (var _k = 0; _k < _half * 2; _k += 2)
            {
                var _y = 62 - clamp(round(_w[min(_from + _k * 4, 699)] * _gain), -50, 50);
                if (_was == undefined) _was = _y;
                ct_pixels(_x - _half + _k, min(_y, _was) - 3, 2, abs(_y - _was) + 7, merge_color(_c, c_white, 0.25));
                _was = _y;
            }
        }
        surface_reset_target();
    };
    static draw_all = function(_mirror)
    {
        var _s = songs[song], _n = array_length(members), _st = stage;
        for (var _i = 0; _i < _n; _i++)
        {
            var _m = members[_i], _v = show.voices[_i], _hop = _v.on ? _m.up : 0, _jump = sin(pi * clamp(1 - _hop, 0, 1)) * (_hop > 0 ? 3.2 : 0);
            _st.tint(colors(_i), 0);
            _st.place(_m.px, _m.py + _jump, _m.pz, _s.sizes, _m.px * 0.12 + 5 * sin(clock * 2 + _i), _v.on ? 1 + 0.10 * _v.hop - 0.06 : 0.90, _v.on ? 0.05 * sin(clock * 3.6 + _i * 1.7) : 0);
            _st.draw(_hop > 0.35 ? _m.wild : _m.calm);
        }
        // the step at the back, with a line of light, and the lamps
        _st.tint(#50486c, 0);
        for (var _i = -2; _i <= 2; _i++)
        {
            _st.tint(#50486c, 0);
            _st.set("u_place", _i * 22, 0, -19, 21.7);
            _st.set("u_turn", 1, 0, 0.5, 0);
            _st.draw(cube);
        }
        for (var _i = 0; _i < _n; _i++)
        {
            _st.tint(colors(_i), show.voices[_i].on ? 0.3 + 2 * show.voices[_i].hop : 0);
            _st.place(members[_i].px, 72 + members[_i].py, members[_i].pz + 20, 4);
            _st.draw(cube);
        }
        _st.tint(c_white, 0);
        for (var _i = -1; _i <= 1; _i += 2) for (var _k = 0; _k < 2; _k++)
        {
            _st.place(_i * 112, _k * 23.5, -22, 1.05 + 0.02 * beat, _i * -14);
            _st.draw(box);
        }
        _st.set("u_job", 6, clock, 1);
        _st.place(0, 0, 0, 1);
        texture_set_stage(shader_get_sampler_index(shd_ct_voxel, "u_map"), surface_get_texture(wall));
        _st.draw(wall_mesh);
        _st.set("u_job", 0, clock, 1);
    };
    static picture = function(_pixels)
    {
        draw_wall();
        if (surface_exists(canvas) && surface_get_width(canvas) != _pixels) surface_free(canvas);
        if (!surface_exists(canvas)) canvas = surface_create(_pixels, round(_pixels * 9 / 16));
        var _st = stage, _s = songs[song], _n = array_length(members), _lamps = array_create(32, 0), _lights = array_create(32, 0), _r = 0.03, _g = 0.02, _b = 0.06, _i, _t = clock;
        for (_i = 0; _i < _n; _i++)
        {
            var _m = members[_i], _v = show.voices[_i], _c = colors(_i), _strong = _v.on ? 0.9 + 2.2 * _v.hop : 0.03;
            _lamps[_i * 4] = _m.px;
            _lamps[_i * 4 + 1] = 74 + _m.py;
            _lamps[_i * 4 + 2] = _m.pz + 20;
            _lamps[_i * 4 + 3] = _strong;
            _lights[_i * 4] = sqr(lerp(color_get_red(_c) / 255, 1, 0.25)) * 1.5;
            _lights[_i * 4 + 1] = sqr(lerp(color_get_green(_c) / 255, 1, 0.25)) * 1.5;
            _lights[_i * 4 + 2] = sqr(lerp(color_get_blue(_c) / 255, 1, 0.25)) * 1.5;
            _r += color_get_red(_c) / 255 * _v.hop * 1.6 / _n;
            _g += color_get_green(_c) / 255 * _v.hop * 1.6 / _n;
            _b += color_get_blue(_c) / 255 * _v.hop * 1.6 / _n;
        }
        surface_set_target(canvas);
        draw_clear(#04030a);
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        gpu_set_cullmode(cull_noculling);
        gpu_set_blendenable(false);
        shader_set(shd_ct_voxel);
        // the camera flies in over the heads of the audience and along the stage
        var _eye, _look, _name = reel != undefined ? reel.name : "", _go = 1 - sqr(1 - min(1, _t / 9.8));
        if (_name == "boy") { _eye = [-52 + 9.6 * _t, 13 + 1.2 * _t, 80 - 1.5 * _t]; _look = [-14 + 2.6 * _t, 19, -2]; }
        else if (_name == "solo") { _eye = [66 - 11.5 * _t, 13 + 1.2 * _t, 92 + 1.0 * _t]; _look = [16 - 2.8 * _t, 24, -8]; }
        else if (_name != "") { _eye = [lerp(-58, 26, _go), lerp(7, 24, _go), lerp(40, 112, _go)]; _look = [lerp(-8, 0, _go), lerp(19, 27, _go), -10]; }
        else { _eye = [34 * sin(_t * 0.23), 22 + 6 * sin(_t * 0.17), 110]; _look = [6 * sin(_t * 0.2), 26, -8]; }
        _st.camera(_eye, _look, 1.75, 2, 400, 0.02 * sin(_t * 0.6));
        _st.set("u_job", 0, _t, 1);
        _st.set_list("u_lamp", _lamps);
        _st.set_list("u_lamp_color", _lights);
        _st.set("u_back", _r, _g, _b, 0);
        // what the floor shows, then the floor over it
        _st.set("u_mirror", -1);
        draw_all();
        _st.set("u_mirror", 1);
        gpu_set_blendenable(true);
        gpu_set_zwriteenable(false);
        _st.set("u_job", 3, _t, 1);
        _st.tint(c_white, 0);
        _st.place(0, 0, 0, 1);
        gpu_set_ztestenable(false);
        _st.draw(floor_mesh);
        gpu_set_ztestenable(true);
        gpu_set_blendenable(false);
        gpu_set_zwriteenable(true);
        _st.set("u_job", 0, _t, 1);
        draw_all();
        _st.tint(#0c0a14, 0);
        _st.place(0, 0, 0, 1);
        _st.set("u_tint", 0.22, 0.20, 0.34, 0);
        _st.draw(edge_mesh);
        // the audience, from behind
        _st.set("u_job", 0, _t, 0.55);
        _st.set("u_back", _r * 1.6, _g * 1.6, _b * 1.6, 0);
        for (_i = 0; _i < 66; _i++)
        {
            var _row = _i div 22, _h = frac(sin(_i * 91.7) * 437.5), _hop = abs(sin(_t * pi / 0.44 / max(0.6, 1 / tempo) + _h * 0.9)) * (2 + 3 * _h) * (0.35 + 0.65 * ct_ease(beat * 2));
            _st.tint(make_color_hsv(floor(_h * 255), 90, 120), 0);
            _st.place((_i mod 22 - 10.5) * 12.5 + 5 * _h + _row * 4, -16.5 + _hop - _row * 2.2, 56 + _row * 13 + 4 * _h, 1, 180 + 20 * (_h - 0.5), 1);
            _st.draw(fans[_h > 0.45 ? 1 : 0]);
        }
        // the light in the smoke
        gpu_set_blendenable(true);
        gpu_set_blendmode(bm_add);
        gpu_set_zwriteenable(false);
        _st.set("u_job", 5, _t, 1);
        for (_i = 0; _i < _n; _i++)
        {
            var _m = members[_i], _v = show.voices[_i];
            _st.tint(colors(_i), _v.on ? 0.10 + 0.55 * _v.hop : 0);
            _st.place(_m.px, _m.py, _m.pz + 1, 1);
            _st.draw(beam);
        }
        // and lights that wander behind the band
        for (_i = 0; _i < 8; _i++)
        {
            _st.tint(colors(_i), 0.10 + 0.24 * beat);
            _st.place((_i - 3.5) * 27, 0, -37, 1, 0, 1, 0.55 * sin(_t * 0.9 + _i * 0.8));
            _st.draw(beam);
        }
        gpu_set_blendmode(bm_normal);
        gpu_set_zwriteenable(true);
        gpu_set_ztestenable(false);
        shader_reset();
        surface_reset_target();
        return glow.add(canvas, 0.85, 0.75, _t);
    };
    static draw = function()
    {
        if (song < 0) return;
        if (wide == 0) wide = reel != undefined ? 3840 : ct_best_width([480, 640, 960, 1280, 1920], method(self, function(_p) { return picture(_p); }));
        var _p = picture(wide);
        gpu_set_tex_filter(true);
        draw_surface_stretched(_p, 0, 0, DEMO_W, DEMO_H);
        gpu_set_tex_filter(false);
        if (reel != undefined) { reel.keep(_p); return; }
        for (var _i = 0; _i < 3; _i++) if (demo_button(600 + _i * 166, 10, 158, 44, songs[_i].name, _i == song, 19) && _i != song) { take(_i); return; }
        var _step = (keyboard_check_pressed(vk_right) ? 1 : 0) - (keyboard_check_pressed(vk_left) ? 1 : 0);
        if (demo_button(1100, 62, 78, 40, "Slower", false, 18)) _step = -1;
        if (demo_button(1186, 62, 78, 40, "Faster", false, 18)) _step = 1;
        if (_step != 0) { tempo = clamp(tempo + 0.25 * _step, 0.5, 2); show.tempo(tempo); }
        for (var _i = 0; _i < array_length(members); _i++) if (keyboard_check_pressed(ord("1") + _i)) show.turn_voice(_i, !show.voices[_i].on);
        show.buttons();
    };
    static clean = function()
    {
        leave();
        glow.free();
        vertex_delete_buffer(fans[0]);
        vertex_delete_buffer(fans[1]);
        vertex_delete_buffer(floor_mesh);
        vertex_delete_buffer(wall_mesh);
        vertex_delete_buffer(edge_mesh);
        vertex_delete_buffer(beam);
        vertex_delete_buffer(box);
        vertex_delete_buffer(cube);
        if (surface_exists(canvas)) surface_free(canvas);
        if (surface_exists(wall)) surface_free(wall);
    };
}
