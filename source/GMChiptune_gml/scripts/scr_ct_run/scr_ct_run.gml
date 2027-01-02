// The page "The run": music that changes with the game. The hero runs in time with the tune. Every crystal brings a voice of the sound chip back,
// and with it the colours of the world. When the monster comes, only drums and bass are left (chiptune_solo does that) until it is beaten.
// Space, the up key or a touch: jump. Nobody can lose.

#macro RUN_LOOP 64     // blocks until the country repeats
#macro RUN_NEAR 5
#macro RUN_DEEP 30

function DemoRunPage() constructor
{
    title = "";
    reel = obj_ct_app.reel;
    stage = new CtStage();
    glow = new CtGlow();
    show = undefined;
    clock = 0;
    wide = 0;
    canvas = -1;
    shade = -1;
    px = 0;                 // the hero, in blocks. Five blocks a second: a block is two sixteenth notes
    py = 0;
    fall = 0;
    flat = 1;
    jumped = false;
    last = 0;
    ring = 60;              // how far the colours have come back
    gray_was = 0;
    gray_now = 0;
    found = 0;
    bits = [];              // cubes that fly
    boss = undefined;
    next_boss = 0;
    dark = 0;
    shake = 0;
    from = 0;
    sun_dir = stage.unit([-0.52, 0.62, 0.58]);

    // ---- the models
    heroes = [];
    for (var _i = 0; _i < 4; _i++)
    {
        var _c = new CtCubes(14, 20, 14), _shell = #ff8a2a, _teal = #5a3cc0, _dark = #241c38, _gold = #ffd84a;
        // a small flying-machine robot that looks towards +x: orange, one wide dark window, a propeller that turns
        _c.put(3, 4, 4, 6, 5, 6, _teal).put(4, 5, 3, 4, 2, 8, _teal).put(2, 9, 3, 10, 5, 8, _shell).put(3, 14, 4, 8, 1, 6, _shell).put(3, 9, 2, 6, 3, 10, _shell).put(11, 10, 3, 1, 3, 8, _dark);
        _c.put(11, 11, 4, 1, 1, 2, #a8ff60, CUBE_GLOW).put(11, 11, 8, 1, 1, 2, #a8ff60, CUBE_GLOW).put(4, 12, 2, 4, 1, 10, _gold).put(1, 10, 5, 1, 3, 4, _gold);
        _c.put(6, 15, 6, 2, 2, 2, _dark);
        if (_i & 1) _c.put(0, 17, 6, 14, 1, 2, _gold);
        else _c.put(6, 17, 0, 2, 1, 14, _gold);
        var _a = [3, 1, -3, -1][_i];
        _c.put(4 + _a, 0, 4, 4, 2, 2, _dark).put(5 + _a div 2, 2, 4, 2, 2, 2, _shell).put(4 - _a, 0, 8, 4, 2, 2, _dark).put(5 - _a div 2, 2, 8, 2, 2, 2, _shell);
        _c.put(5 - _a, 5, 2, 2, 2, 2, _shell).put(5 + _a, 5, 10, 2, 2, 2, _shell).put(5 - _a, 4, 2, 2, 1, 2, _dark).put(5 + _a, 4, 10, 2, 1, 2, _dark);
        array_push(heroes, _c.build());
    }
    var _g = new CtCubes(9, 13, 9);
    for (var _y = 0; _y < 13; _y++) for (var _x = 0; _x < 9; _x++) for (var _z = 0; _z < 9; _z++)
        if (abs(_x - 4) + abs(_z - 4) <= 4.5 - abs(_y - 6) * 0.72) _g.put(_x, _y, _z, 1, 1, 1, make_color_hsv(0, 0, 255 - 12 * ((_x + _y + _z) mod 3)), CUBE_TINT + CUBE_GLOW);
    gem = _g.build();
    var _q = new CtCubes(1, 1, 1);
    cube = _q.put(0, 0, 0, 1, 1, 1, #ffffff, CUBE_TINT).build();
    monsters = [];
    for (var _i = 0; _i < 2; _i++)
    {
        var _c = new CtCubes(20, 22, 16), _p = #6a30b0, _d = #401c78, _s = #ffe8b0;
        // it looks towards -x
        _c.put(3, 2, 2, 14, 13, 12, _p).put(2, 4, 3, 1, 9, 10, _p).put(5, 15, 3, 10, 2, 10, _p).put(4, 0, 2, 5, 2, 4, _d).put(4, 0, 10, 5, 2, 4, _d).put(12, 0, 2, 4, 2, 4, _d).put(12, 0, 10, 4, 2, 4, _d);
        _c.put(6, 17, 2, 3, 3, 2, _s).put(6, 17, 12, 3, 3, 2, _s).put(5, 19, 1, 2, 3, 2, _s).put(5, 19, 13, 2, 3, 2, _s);
        for (var _k = 0; _k < 4; _k++) _c.put(15 + _k mod 2, 4 + _k * 3, 7, 3, 2, 2, #ff8a30);
        _c.put(1, 9, 3, 1, 3, 3, #ffef40, CUBE_GLOW).put(1, 9, 10, 1, 3, 3, #ffef40, CUBE_GLOW).put(1, 9, 5, 1, 2, 1, #200818).put(1, 9, 10, 1, 2, 1, #200818).put(1, 12, 3, 1, 1, 4, _d).put(1, 12, 9, 1, 1, 4, _d);
        _c.put(1, _i == 0 ? 5 : 3, 4, 1, _i == 0 ? 2 : 5, 8, #200818);
        for (var _k = 0; _k < 4; _k++) _c.put(1, _i == 0 ? 6 : 7, 4 + _k * 2, 1, 1, 1, _s);
        _c.put(7, 5 + _i * 3, 0, 3, 4, 2, _d).put(7, 5 + _i * 3, 14, 3, 4, 2, _d);
        array_push(monsters, _c.build());
    }
    trees = [];
    for (var _i = 0; _i < 3; _i++)
    {
        var _c = new CtCubes(15, 24, 15), _leaf = [ #58b83c, #f08a38, #f070a0][_i];
        _c.put(6, 0, 6, 3, 10, 3, #7a4a2c).put(5, 0, 7, 1, 2, 1, #7a4a2c).put(9, 0, 6, 1, 1, 2, #7a4a2c);
        for (var _y = 7; _y < 23; _y++) for (var _x = 0; _x < 15; _x++) for (var _z = 0; _z < 15; _z++)
        {
            var _r = sqrt(sqr(_x - 7) + sqr((_y - 14.5) * 0.92) + sqr(_z - 7)) + 1.3 * (((_x * 73 + _y * 151 + _z * 283 + _i * 31) * 7919) mod 1009) / 1009;
            if (_r < 7.7) _c.put(_x, _y, _z, 1, 1, 1, merge_color(_leaf, c_white, 0.22 * (((_x * 37 + _y * 91 + _z * 57) mod 11) / 11) * (_y / 24)));
        }
        array_push(trees, _c.build());
    }
    var _cl = new CtCubes(26, 8, 12);
    _cl.put(3, 0, 2, 20, 4, 8, #ffffff).put(0, 1, 4, 26, 2, 5, #ffffff).put(7, 4, 3, 8, 3, 6, #ffffff).put(15, 4, 4, 5, 2, 4, #ffffff);
    cloud = _cl.build();
    sky_mesh = ct_flat([[-400, 220, 0], [400, 220, 0], [-400, -60, 0], [400, -60, 0]], [[1, 0], [1, 0], [1, 0], [1, 0]], [0, 0, 1]);
    water_mesh = ct_flat([[-90, 0, -60], [90, 0, -60], [-90, 0, 20], [90, 0, 20]], [[1, 0], [1, 0], [1, 0], [1, 0]]);

    // ---- the country: a height for every place
    /// Is there a hole in the road? Every crystal hangs above one
    static hole = function(_x) { var _m = ((_x mod 16) + 16) mod 16; return _m == 7 || _m == 8; };
    static height = function(_x, _z)
    {
        _x = ((_x mod RUN_LOOP) + RUN_LOOP) mod RUN_LOOP;
        if (_z >= -1 && _z <= 1) return hole(_x) ? -3 : 0;
        var _a = _x / RUN_LOOP * 2 * pi, _n = sin(_a * 5 + _z * 0.45) + sin(_a * 9 - _z * 0.7 + 1) * 0.7 + sin(_a * 3 + _z * 0.21 + 4);
        if (_z > 1) return _z == 2 && _n > -1.2 ? (hole(_x) ? -3 : 0) : (_n > 0.9 ? -1 : -3);
        if (_z == -2) return _n > 0.4 ? 1 : 0;
        return max(0, floor((-_z - 2) * 0.27 + _n * (0.9 + min(1.5, -_z * 0.07)) + 0.4));
    };
    land = [];
    static _around = [[1, 0], [-1, 0], [0, 1], [0, -1]];
    props = [];
    for (var _part = 0; _part < 4; _part++)
    {
        var _to = vertex_create_buffer(), _w = RUN_LOOP div 4;
        vertex_begin(_to, ct_format());
        for (var _x = _part * _w; _x < (_part + 1) * _w; _x++) for (var _z = -RUN_DEEP; _z <= RUN_NEAR; _z++)
        {
            var _h = height(_x, _z);
            if (_h < -2) continue;
            var _q1 = frac(sin(_x * 127.1 + _z * 311.7) * 4375.85), _road = abs(_z) <= 1;
            var _top = _road ? merge_color(#f0c878, #e0a858, 0.55 * ((_x + _z) & 1)) : merge_color(_h > 7 ? #f4f6ff : (_h > 5 ? #b8a898 : #6cc848), #3c9c48, _h > 5 ? 0.05 : _q1 * 0.55);
            var _open = [1, 1, 1, 1];
            for (var _i = 0; _i < 4; _i++)
            {
                // the order of ct_side for a top: first along x, then along z
                var _a = (_i & 1) * 2 - 1, _b = (_i & 2) - 1;
                _open[_i] = 1 - 0.17 * ((height(_x + _a, _z) > _h ? 1 : 0) + (height(_x, _z + _b) > _h ? 1 : 0) + (height(_x + _a, _z + _b) > _h ? 1 : 0));
            }
            ct_side(_to, _x + 0.5, _h, _z, 0, 1, 0, 0.5, _top, 1, _open, 0);
            for (var _s = 0; _s < 4; _s++)
            {
                var _dx = _around[_s][0], _dz = _around[_s][1], _l = height(_x + _dx, _z + _dz);
                for (var _y = _h - 1; _y >= max(_l, -3); _y--)
                {
                    var _dirt = merge_color(_y > 4 ? #a89888 : #a86a40, #6c4030, frac(sin(_x * 17.1 + _y * 91.7 + _z * 37.3) * 918.3) * 0.5), _d1 = _y == _l ? 0.62 : 1;
                    if (_y == _h - 1) _dirt = merge_color(_dirt, _top, 0.55);
                    ct_side(_to, _x + 0.5 + _dx * 0.5, _y + 0.5, _z + _dz * 0.5, _dx, 0, _dz, 0.5, _dirt, 1, [_d1, _d1, 1, 1], 0);
                }
            }
            if (!_road && _h >= 0 && _h < 6 && _z < -2 && _q1 > 0.945) array_push(props, { px: _x + 0.5, py: _h, pz: _z, kind: floor(_q1 * 1000) mod 3, size: 0.13 + 0.05 * frac(_q1 * 77), turn: floor(_q1 * 9000) mod 360 });
        }
        vertex_end(_to);
        vertex_freeze(_to);
        array_push(land, _to);
    }

    static begin_run = function()
    {
        show = new CtShow("hero.nsf", 0.7);
        var _all = reel != undefined && reel.name == "boss";
        for (var _i = 0; _i < array_length(show.voices); _i++) show.turn_voice(_i, _all || _i == 3);
        found = _all ? 5 : 1;
        gray_now = _all ? 1 : 0;
        gray_was = gray_now;
        from = reel != undefined ? (_all ? 11 : 4) : 2;
        next_boss = _all ? 19 : 90;
        px = from;
        last = floor(px);
    };
    /// The voices of the tune in the order in which the crystals bring them back: bass, harmony, melody, and the beat of the samples
    static order = [3, 2, 1, 0, 4];
    static burst = function(_x, _y, _z, _n, _color, _wild)
    {
        for (var _i = 0; _i < _n; _i++)
        {
            var _a = _i * 2.399, _h = frac(sin(_i * 78.2 + _x) * 437.5), _c = _color;
            if (_c < 0) _c = make_color_hsv((_i * 41) mod 255, 190, 255);
            array_push(bits, { bx: _x, by: _y, bz: _z, vx: cos(_a) * _wild * (0.4 + _h) + 4, vy: (2.5 + 6 * _h) * sqrt(_wild) * 0.6, vz: sin(_a) * _wild * (0.3 + _h * 0.7), life: 1, size: 0.10 + 0.14 * _h, color: _c });
        }
    };
    static jump = function()
    {
        if (jumped) return;
        jumped = true;
        fall = 11.2;
        flat = 1.25;
    };
    static step = function(_dt)
    {
        if (reel != undefined) _dt = 1 / 60;
        if (show == undefined) begin_run();
        clock += _dt;
        show.step(_dt);
        // the place follows the tune, so steps and crystals are always in time
        var _before = px;
        px = max(px, from + show.seconds() * 5);
        if (px - _before > 2) last = floor(px);
        // ---- a crystal every 8 blocks (a bar of the tune), every other one over a hole in the road
        if (reel != undefined) script();
        else if (keyboard_check_pressed(vk_space) || keyboard_check_pressed(vk_up) || (mouse_check_button_pressed(mb_left) && device_mouse_y_to_gui(0) > 60 && device_mouse_y_to_gui(0) < 655)) jump();
        fall -= 32 * _dt;
        py += fall * _dt;
        var _ground = hole(floor(px)) && !jumped && boss == undefined ? -1.2 : 0;
        if (py <= 0 && fall < 0 && (!hole(floor(px)) || boss != undefined))
        {
            if (jumped || py < -0.05) flat = 0.72;
            py = 0;
            fall = 0;
            jumped = false;
        }
        else if (py < -1.3)
        {
            // the water throws the hero back up
            burst(px, -1, 0, 14, #b8f0ff, 3);
            fall = 12.5;
            jumped = true;
        }
        flat += (1 - flat) * min(1, _dt * 9);
        ring += _dt * 26;
        shake = max(0, shake - _dt * 3);
        var _near = floor(px / 8 + 0.5) * 8;
        if (_near > last && abs(px - _near) < 0.5 && boss == undefined && py > 0.75)
        {
            last = _near;
            take_gem(_near);
        }
        // ---- the monster
        if (boss == undefined && px > next_boss && found >= 5) boss = { side: 9, high: 14, drop: 0, hits: 0, size: 0.165, wait: 0, flat: 1, was: 0 };
        if (boss != undefined) fight(_dt);
        dark += ((boss != undefined && boss.hits < 3 ? 1 : 0) - dark) * min(1, _dt * 7);
        for (var _i = array_length(bits) - 1; _i >= 0; _i--)
        {
            var _b = bits[_i];
            _b.life -= _dt * 0.75;
            _b.vy -= 17 * _dt;
            _b.bx += _b.vx * _dt;
            _b.by += _b.vy * _dt;
            _b.bz += _b.vz * _dt;
            if (_b.by < 0.1 && _b.vy < 0 && !hole(floor(_b.bx))) { _b.by = 0.1; _b.vy *= -0.45; }
            if (_b.life <= 0) array_delete(bits, _i, 1);
        }
    };
    static take_gem = function(_x)
    {
        burst(_x, 2.1, 0, 26, gem_color(_x), 5);
        flat = 1.15;
        if (found >= 5) return;
        show.turn_voice(order[found], true);
        found++;
        gray_was = gray_now;
        gray_now = [0, 0, 0.34, 0.62, 0.86, 1][found];
        ring = 0;
    };
    static gem_color = function(_x)
    {
        static _list = [ #40c8ff, #ffc030, #ff5060, #f870f0, #70f060];
        return _list[((_x div 8) mod 5 + 5) mod 5];
    };
    /// It falls from the sky. Jump on its head three times
    static fight = function(_dt)
    {
        var _b = boss;
        if (_b.drop == 0)
        {
            _b.high = max(0, _b.high - 34 * _dt);
            if (_b.high <= 0)
            {
                _b.drop = 1;
                shake = 1;
                _b.flat = 0.65;
                burst(px + _b.side, 0.2, 0, 30, #e0c090, 7);
                // only the bass (the triangle) and the drums
                for (var _i = 0; _i < array_length(show.voices); _i++) show.turn_voice(_i, _i == 2 || _i == 3);
                if (reel == undefined) chiptune_solo(show.music, [show.voices[2].index, show.voices[3].index]);
            }
            return;
        }
        _b.flat += (1 - _b.flat) * min(1, _dt * 8);
        if (_b.hits >= 3)
        {
            _b.wait += _dt;
            if (_b.wait > 0.4) { next_boss = px + 110; boss = undefined; last = floor(px); }
            return;
        }
        // one sixteenth note is half a block: it comes near in two beats, and goes back in two
        _b.wait += _dt;
        var _k = _b.wait / 1.6, _c = frac(_k);
        _b.side = lerp(0.4, 8, abs(cos(pi * _c)));
        _b.high = abs(sin(_b.wait / 0.4 * pi)) * 0.5;
        var _head = _b.high + 20 * _b.size * 0.95;
        if (abs(_b.side) < 2.0 && fall < 0 && py < _head && py > _head - 1.6)
        {
            _b.hits++;
            _b.flat = 0.5;
            shake = 0.5;
            fall = 13;
            jumped = true;
            burst(px + _b.side, _head, 0, 22, #b070ff, 6);
            _b.size *= 0.84;
            if (_b.hits >= 3)
            {
                burst(px + _b.side, 1.5, 0, 90, -1, 9);
                shake = 1;
                _b.wait = 0;
                for (var _i = 0; _i < array_length(show.voices); _i++) { show.voices[_i].on = true; chiptune_voice_mute(show.music, show.voices[_i].index, false); }
                ring = 0;
                gray_was = 0.6;
            }
        }
    };
    /// The hero of the film clips jumps by itself
    static script = function()
    {
        var _t = reel.time();
        if (boss == undefined)
        {
            var _next = ceil((px - 0.6) / 8) * 8;
            if (_next - px < 1.75 && _next - px > 1.2 && _next > last) jump();
        }
        else if (boss.drop == 1 && boss.hits < 3 && boss.side < 4.6 && frac(boss.wait / 1.6) < 0.5) jump();
        if (_t >= (reel.name == "boss" ? 8.8 : 9.6)) reel.finish();
    };

    static draw_things = function(_all)
    {
        var _st = stage, _w = RUN_LOOP div 4, _first = floor((px - 34) / _w);
        _st.tint(c_white, 0);
        for (var _i = _first; _i < _first + 6; _i++)
        {
            _st.place(floor(_i / 4) * RUN_LOOP, 0, 0, 1);
            _st.draw(land[((_i mod 4) + 4) mod 4]);
        }
        for (var _i = 0; _i < array_length(props); _i++)
        {
            var _p = props[_i], _x = _p.px + floor((px - _p.px) / RUN_LOOP + 0.5) * RUN_LOOP;
            if (abs(_x - px) > 32) continue;
            _st.place(_x, _p.py, _p.pz, _p.size, _p.turn, 1 + 0.03 * sin(clock * 7.854 + _p.px), 0.03 * sin(clock * 1.9 + _p.px));
            _st.draw(trees[_p.kind]);
        }
        // the hero
        var _run = floor(px * 2.4) mod 4;
        if (jumped) _run = floor(clock * 20) & 1;      // the propeller turns faster
        _st.place(px, py, 0, 0.098, 0, flat, jumped ? 0.03 : 0.10);
        _st.draw(heroes[_run]);
        if (boss != undefined && boss.hits < 3)
        {
            _st.place(px + boss.side, boss.high, 0, boss.size, 32, boss.flat, 0);
            _st.draw(monsters[boss.side < 4.5 || boss.drop == 0 ? 1 : 0]);
        }
        for (var _i = 0; _i < array_length(bits); _i++)
        {
            var _b = bits[_i];
            _st.tint(_b.color, 0.35);
            _st.place(_b.bx, _b.by, _b.bz, _b.size * 2 * min(1, _b.life * 2.5), _b.life * 400);
            _st.draw(cube);
        }
        if (boss == undefined)
        {
            var _g = ceil((px - 3) / 8) * 8;
            for (var _i = 0; _i < 6; _i++)
            {
                var _x = _g + _i * 8;
                if (_x <= last) continue;
                _st.tint(gem_color(_x), 0.15);
                _st.place(_x, 1.75 + 0.12 * sin(clock * 3.927 + _i), 0, 0.085, clock * 130 + _i * 40);
                _st.draw(gem);
            }
        }
        _st.tint(c_white, 0);
    };
    static picture = function(_pixels)
    {
        if (surface_exists(canvas) && surface_get_width(canvas) != _pixels) surface_free(canvas);
        if (!surface_exists(canvas)) canvas = surface_create(_pixels, round(_pixels * 9 / 16));
        var _size = wide == 0 || wide > 900 ? 2048 : 1024, _st = stage, _t = clock;
        if (surface_exists(shade) && surface_get_width(shade) != _size) surface_free(shade);
        if (!surface_exists(shade)) shade = surface_create(_size, _size);
        gpu_set_cullmode(cull_noculling);
        gpu_set_blendenable(false);
        // ---- from the sun: how far is everything
        surface_set_target(shade);
        draw_clear(c_white);
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        shader_set(shd_ct_voxel);
        var _sun = _st.sun([px + 3, 0, -6], sun_dir, 21, 90);
        _st.as_sun(_sun);
        _st.set("u_job", 2, _t, 1);
        draw_things();
        shader_reset();
        surface_reset_target();
        // ---- the picture
        surface_set_target(canvas);
        draw_clear(c_black);
        shader_set(shd_ct_voxel);
        _sun = _st.sun([px + 3, 0, -6], sun_dir, 21, 90);
        var _name = reel != undefined ? reel.name : "", _sx = shake * 0.16 * sin(_t * 71), _sy = shake * 0.16 * sin(_t * 57 + 1), _eye, _look;
        if (_name == "gems") { var _k = ct_ease(_t / 7); _eye = [px + lerp(-3.4, 1.5, _k), lerp(1.7, 4.3, _k), lerp(4.6, 11.0, _k)]; _look = [px + lerp(2.2, 2.6, _k), lerp(1.5, 1.7, _k), lerp(-0.5, -2.5, _k)]; }
        else if (_name == "boss") { var _k = ct_ease(_t / 5); _eye = [px + lerp(1.0, 4.4, _k), lerp(4.0, 2.5, _k), lerp(10.5, 9.4, _k)]; _look = [px + lerp(2.6, 3.3, _k), 1.9, -2]; }
        else { _eye = [px + 1.5 + sin(_t * 0.3), 4.3 + 0.6 * sin(_t * 0.23), 11]; _look = [px + 3, 1.7, -2.5]; }
        _eye[0] += _sx;
        _eye[1] += _sy;
        _st.camera(_eye, _look, 1.9, 0.5, 300);
        _st.set("u_sun", sun_dir[0], sun_dir[1], sun_dir[2], 1.9);
        _st.set("u_back", 0.90, 0.74, 0.60, 0.00016);
        _st.set("u_wave", px, 0, 0, ring * ring * 0.09 + ring * 1.0);
        _st.set("u_gray", gray_was, gray_now, dark * 0.50, dark * 0.40);
        texture_set_stage(shader_get_sampler_index(shd_ct_voxel, "u_map"), surface_get_texture(shade));
        gpu_set_tex_filter_ext(shader_get_sampler_index(shd_ct_voxel, "u_map"), false);
        gpu_set_zwriteenable(false);
        _st.set("u_job", 7, _t, 1);
        _st.tint(c_white, 0);
        _st.place(px, 0, -120, 1);
        _st.draw(sky_mesh);
        _st.place(px + 150, 0, 0, 1, 90);
        _st.draw(sky_mesh);
        _st.place(px - 150, 0, 0, 1, 90);
        _st.draw(sky_mesh);
        gpu_set_zwriteenable(true);
        _st.set("u_job", 1, _t, 1, 1 / _size);
        _st.set("u_back", 0.90, 0.74, 0.60, 0.00003);
        for (var _i = 0; _i < 9; _i++)
        {
            var _x = px - 70 + (((_i * 37 - _t * 1.2 - px * 0.55) mod 150) + 150) mod 150;
            _st.place(_x, 17 + (_i * 7) mod 12, -46 - (_i * 5) mod 14, 0.52 + 0.1 * (_i mod 3), 0);
            _st.draw(cloud);
        }
        _st.set("u_back", 0.72, 0.66, 0.62, 0.00016);
        draw_things();
        _st.set("u_job", 4, _t, 1);
        _st.place(px, -1.25, 0, 1);
        _st.draw(water_mesh);
        gpu_set_ztestenable(false);
        gpu_set_blendenable(true);
        shader_reset();
        surface_reset_target();
        return glow.add(canvas, 0.55, 0.55, _t);
    };
    static draw = function()
    {
        if (show == undefined) return;
        if (wide == 0) wide = reel != undefined ? 3840 : ct_best_width([480, 640, 960, 1280, 1920], method(self, function(_p) { return picture(_p); }));
        var _p = picture(wide);
        gpu_set_tex_filter(true);
        draw_surface_stretched(_p, 0, 0, DEMO_W, DEMO_H);
        gpu_set_tex_filter(false);
        if (reel != undefined) { reel.keep(_p); return; }
        demo_text(640, 676, boss != undefined ? "Jump on its head! Only drums and bass play" : (found < 5 ? "Space or touch: jump. Each crystal brings back a voice of the music" : "Space or touch: jump"), c_white, 24, fa_center);
    };
    static clean = function()
    {
        if (show != undefined) show.free();
        glow.free();
        var _all = [heroes, monsters, trees, land, [gem, cube, cloud, sky_mesh, water_mesh]];
        for (var _i = 0; _i < array_length(_all); _i++) for (var _k = 0; _k < array_length(_all[_i]); _k++) vertex_delete_buffer(_all[_i][_k]);
        if (surface_exists(canvas)) surface_free(canvas);
        if (surface_exists(shade)) surface_free(shade);
    };
}
