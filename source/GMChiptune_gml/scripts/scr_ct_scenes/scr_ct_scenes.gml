// What the pages "The concert", "Waves" and "The run" share: the music with every voice on its own, models made of cubes, a camera, the glow
// around lights, and the writing of film clips.

/// A tune and, for the picture, each of its voices alone
function CtShow(_file, _gain) constructor
{
    path = "chiptune_room/" + _file;
    reel = obj_ct_app.reel;
    voices = [];
    frame = 0;
    var _probe = chiptune_load(path), _n = chiptune_voice_count(_probe);
    chiptune_free(_probe);
    for (var _i = 0; _i < _n; _i++)
    {
        var _v = new CtVoice(path, _i), _heard = false;
        repeat (12)
        {
            _v.follow(_v.at + ROOM_RATE div 2);
            if (_v.most > 0.003) { _heard = true; break; }
        }
        if (_heard && array_length(voices) < 8) { _v.follow(0); _v.loud = 0; array_push(voices, _v); }
        else _v.free();
    }
    music = chiptune_load(path);
    chiptune_set_option(music, ChiptuneOption.Loop, 1);
    chiptune_set_option(music, ChiptuneOption.Gain, _gain);
    player = undefined;
    if (reel != undefined) chiptune_set_option(music, ChiptuneOption.SampleRate, ROOM_RATE);
    else
    {
        player = new ChiptunePlayer(music, { loop: true, gain: 0.8 });
        player.play();
    }

    /// The place in the tune, in seconds
    static seconds = function() { return player != undefined ? player.position() : chiptune_get_state(music).rendered_seconds; };
    static step = function(_dt)
    {
        if (reel != undefined) reel.take(music);
        frame = floor(seconds() * ROOM_RATE);
        ct_follow_all(voices, player, frame);
        for (var _i = 0; _i < array_length(voices); _i++)
        {
            var _v = voices[_i];
            _v.hop += ((_v.on ? _v.loud : 0) - _v.hop) * min(1, _dt * 22);
        }
    };
    static turn_voice = function(_i, _on)
    {
        if (_i >= array_length(voices) || voices[_i].on == _on) return;
        voices[_i].on = _on;
        chiptune_voice_mute(music, voices[_i].index, !_on);
    };
    static tempo = function(_tempo) { chiptune_set_option(music, ChiptuneOption.Tempo, _tempo); };
    /// What makes the wave of a voice fill its place, more when it is loud: a picture of its form, not a measurement
    static tall = function(_v)
    {
        var _w = _v.wave, _most = 0;
        for (var _k = 0; _k < 700; _k += 5) _most = max(_most, abs(_w[_k]));
        return _most < 0.0008 ? 0 : (0.25 + 0.75 * _v.hop) / _most;
    };
    /// Where a wave goes up through zero: a picture that begins there stands still
    static begin_of = function(_v)
    {
        var _w = _v.wave;
        for (var _k = 1; _k < 360; _k++) if (_w[_k - 1] < 0 && _w[_k] >= 0) return _k;
        return 0;
    };
    /// The buttons of the voices, below the picture
    static buttons = function()
    {
        var _n = array_length(voices), _w = min(210, 1232 / max(_n, 1));
        for (var _i = 0; _i < _n; _i++)
            if (demo_button(640 - _w * _n / 2 + _i * _w, 664, _w - 8, 42, voices[_i].name, voices[_i].on, 18)) turn_voice(_i, !voices[_i].on);
    };
    static free = function()
    {
        for (var _i = 0; _i < array_length(voices); _i++) voices[_i].free();
        voices = [];
        if (player != undefined) player.destroy();
        else if (music > 0) chiptune_free(music);
        player = undefined;
        music = 0;
    };
}

/// A film clip: GMCHIPTUNE_SHOW=<name>[-<keep one picture in N>] writes 60 pictures a second to the folder chiptune_show in the save folder
/// (raw RGBA, 1920 x 1080; with -N PNG), and the sound of exactly that time
function CtReel(_text) constructor
{
    var _p = string_split(_text, "-");
    name = _p[0];
    every = array_length(_p) > 1 ? real(_p[1]) : 0;
    nr = 0;
    written = 0;
    quiet = false;      // before the clip begins: the sound is not kept
    sound = buffer_create(ROOM_RATE * 4 * 30, buffer_fixed, 4);
    buffer_fill(sound, 0, buffer_u8, 0, buffer_get_size(sound));
    small = -1;
    if (directory_exists("chiptune_show")) directory_destroy("chiptune_show");
    directory_create("chiptune_show");
    static time = function() { return nr / 60; };
    /// One sixtieth of a second of the music
    static take = function(_music)
    {
        chiptune_render(_music, sound, written, ROOM_RATE div 60);
        if (!quiet) written += (ROOM_RATE div 60) * 4;
    };
    static keep = function(_surface)
    {
        var _name = "chiptune_show/" + string_replace_all(string_format(nr, 4, 0), " ", "0");
        nr++;
        if (every > 0 && (nr - 1) mod every > 0) return;
        if (!surface_exists(small)) small = surface_create(1920, 1080);
        surface_set_target(small);
        gpu_set_tex_filter(true);
        gpu_set_blendenable(false);
        draw_surface_stretched(_surface, 0, 0, 1920, 1080);
        gpu_set_blendenable(true);
        gpu_set_tex_filter(false);
        surface_reset_target();
        if (every > 0) { surface_save(small, _name + ".png"); return; }
        var _b = buffer_create(1920 * 1080 * 4, buffer_fixed, 1);
        buffer_get_surface(_b, small, 0);
        buffer_save(_b, _name + ".raw");
        buffer_delete(_b);
    };
    static finish = function()
    {
        var _b = buffer_create(44 + written, buffer_fixed, 1), _u = buffer_u32;
        buffer_write(_b, buffer_text, "RIFF"); buffer_write(_b, _u, 36 + written);
        buffer_write(_b, buffer_text, "WAVEfmt "); buffer_write(_b, _u, 16);
        buffer_write(_b, buffer_u16, 1); buffer_write(_b, buffer_u16, 2);
        buffer_write(_b, _u, ROOM_RATE); buffer_write(_b, _u, ROOM_RATE * 4);
        buffer_write(_b, buffer_u16, 4); buffer_write(_b, buffer_u16, 16);
        buffer_write(_b, buffer_text, "data"); buffer_write(_b, _u, written);
        buffer_seek(sound, buffer_seek_start, 0);
        for (var _i = 0; _i < written; _i += 4) buffer_write(_b, _u, buffer_read(sound, _u));
        buffer_save(_b, "chiptune_show/sound.wav");
        buffer_delete(_b);
        show_debug_message("clip done");
        game_end();
    };
}

// ------------------------------------------------------------------------------------------------------------- models made of cubes

#macro CUBE_TINT 0x1000000     // a cube that takes the colour of the one who wears it: the colour is only its lightness
#macro CUBE_GLOW 0x2000000

function ct_format()
{
    static _f = undefined;
    if (_f == undefined)
    {
        vertex_format_begin();
        vertex_format_add_position_3d();
        vertex_format_add_normal();
        vertex_format_add_color();
        vertex_format_add_texcoord();
        _f = vertex_format_end();
    }
    return _f;
}
/// One side of a cube. _x, _y, _z: its middle; _n: where it looks; _h: half its size; _open: how open each of its four corners is
function ct_side(_to, _x, _y, _z, _nx, _ny, _nz, _h, _color, _alpha, _open, _glow)
{
    // two directions along the side
    var _ux = _ny != 0 || _nz != 0 ? 1 : 0, _uz = _nx != 0 ? 1 : 0, _vy = _ny == 0 ? 1 : 0, _vz = _ny != 0 ? 1 : 0;
    static _order = [0, 1, 2, 2, 1, 3];
    static _flip = [1, 3, 0, 0, 3, 2];
    var _list = _open[0] + _open[3] < _open[1] + _open[2] ? _order : _flip;
    for (var _i = 0; _i < 6; _i++)
    {
        var _k = _list[_i], _a = (_k & 1) * 2 - 1, _b = (_k & 2) - 1;
        vertex_position_3d(_to, _x + _ux * _a * _h, _y + _vy * _b * _h, _z + (_uz * _a + _vz * _b) * _h);
        vertex_normal(_to, _nx, _ny, _nz);
        vertex_color(_to, _color, _alpha);
        vertex_texcoord(_to, _open[_k], _glow);
    }
}

/// A box of cubes to draw in
function CtCubes(_w, _h, _d) constructor
{
    w = _w;
    h = _h;
    d = _d;
    cells = array_create(_w * _h * _d, -1);
    static put = function(_x, _y, _z, _w, _h, _d, _color, _flags = 0)
    {
        for (var _k = max(0, _z); _k < min(d, _z + _d); _k++) for (var _j = max(0, _y); _j < min(h, _y + _h); _j++) for (var _i = max(0, _x); _i < min(w, _x + _w); _i++)
            cells[_i + w * (_j + h * _k)] = _color < 0 ? -1 : _color + _flags;
        return self;
    };
    static get = function(_x, _y, _z)
    {
        if (_x < 0 || _y < 0 || _z < 0 || _x >= w || _y >= h || _z >= d) return -1;
        return cells[_x + w * (_y + h * _z)];
    };
    /// Its sides that can be seen. The model stands on y = 0 in the middle of x and z
    static build = function()
    {
        static _around = [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]];
        var _to = vertex_create_buffer(), _open = [1, 1, 1, 1], _x, _y, _z, _s, _i, _c, _n, _ux, _uz, _vy, _vz, _px, _py, _pz, _s1, _s2, _s3, _a, _b;
        vertex_begin(_to, ct_format());
        for (_z = 0; _z < d; _z++) for (_y = 0; _y < h; _y++) for (_x = 0; _x < w; _x++)
        {
            _c = cells[_x + w * (_y + h * _z)];
            if (_c < 0) continue;
            for (_s = 0; _s < 6; _s++)
            {
                _n = _around[_s];
                _px = _x + _n[0];
                _py = _y + _n[1];
                _pz = _z + _n[2];
                if (get(_px, _py, _pz) >= 0) continue;
                _ux = _s > 1 ? 1 : 0;
                _uz = 1 - _ux;
                _vz = _s == 2 || _s == 3 ? 1 : 0;
                _vy = 1 - _vz;
                for (_i = 0; _i < 4; _i++)
                {
                    _a = (_i & 1) * 2 - 1;
                    _b = (_i & 2) - 1;
                    _s1 = get(_px + _ux * _a, _py, _pz + _uz * _a) >= 0 ? 1 : 0;
                    _s2 = get(_px, _py + _vy * _b, _pz + _vz * _b) >= 0 ? 1 : 0;
                    _s3 = get(_px + _ux * _a, _py + _vy * _b, _pz + _uz * _a + _vz * _b) >= 0 ? 1 : 0;
                    _open[_i] = 1 - 0.20 * (_s1 + _s2 + _s3);
                }
                ct_side(_to, _x + 0.5 - w / 2 + _n[0] / 2, _y + 0.5 + _n[1] / 2, _z + 0.5 - d / 2 + _n[2] / 2, _n[0], _n[1], _n[2], 0.5,
                    _c & 0xFFFFFF, _c & CUBE_TINT ? 0 : 1, _open, _c & CUBE_GLOW ? 1 : 0);
            }
        }
        vertex_end(_to);
        vertex_freeze(_to);
        return _to;
    };
}

/// A creature of the demo made of cubes, 16 x 18 x 10. _kind: which of the five; _up: its arms are up and its mouth is open;
/// _plays: "guitar", "keys", "bass", "drums", "horn" or ""
function ct_creature(_kind, _up, _plays)
{
    var _c = new CtCubes(18, 20, 10), _t = CUBE_TINT, _white = #f4f0ff, _black = #15121c, _w = #ffffff, _g = #b0b0b0, _l = 5, _r = 12;
    // body, belly, feet
    _c.put(_l, 3, 3, 8, 9, 5, _w, _t).put(_l + 1, 2, 3, 6, 11, 5, _w, _t).put(_l + 2, 3, 8, 4, 3, 1, _g, _t);
    _c.put(_l, 0, 4, 3, 3, 4, _g, _t).put(_r - 2, 0, 4, 3, 3, 4, _g, _t).put(_l + 3, 0, 4, 2, 2, 4, -1);
    switch (_kind mod 5)
    {
        case 0: _c.put(_l, 12, 4, 2, 4, 2, _w, _t).put(_r - 1, 12, 4, 2, 4, 2, _w, _t).put(_l, 15, 4, 1, 2, 2, #fff2c0).put(_r, 15, 4, 1, 2, 2, #fff2c0); break;      // horns
        case 1: _c.put(_l + 2, 13, 3, 4, 2, 5, _w, _t).put(_l + 3, 15, 4, 2, 1, 3, _w, _t).put(_l - 1, 5, 4, 1, 5, 3, _w, _t).put(_r + 1, 5, 4, 1, 5, 3, _w, _t); break; // round
        case 2: _c.put(_l + 3, 13, 5, 2, 3, 1, _g, _t).put(_l + 2, 16, 4, 4, 3, 3, #fff6b0, CUBE_GLOW); break;                                                  // a lamp on its head
        case 3: _c.put(_l - 1, 11, 4, 3, 5, 2, _w, _t).put(_r - 1, 11, 4, 3, 5, 2, _w, _t).put(_l, 12, 5, 1, 3, 1, #ffb0c0).put(_r, 12, 5, 1, 3, 1, #ffb0c0); break; // ears
        default: _c.put(_l + 3, 13, 4, 2, 5, 2, _w, _t).put(_l + 1, 13, 4, 2, 3, 2, _w, _t).put(_r - 2, 13, 4, 2, 3, 2, _w, _t); break;                          // a crest
    }
    // the face
    _c.put(_l + 1, 8, 7, 2, 3, 1, _white).put(_r - 2, 8, 7, 2, 3, 1, _white).put(_l + 2, 8, 7, 1, 2, 1, _black).put(_r - 2, 8, 7, 1, 2, 1, _black);
    if (_up) _c.put(_l + 2, 4, 7, 4, 3, 1, _black).put(_l + 3, 4, 7, 2, 1, 1, #ff5070);
    else _c.put(_l + 3, 6, 7, 2, 1, 1, _black);
    // the arms
    if (_up) _c.put(_l - 2, 7, 4, 2, 6, 3, _w, _t).put(_r + 1, 7, 4, 2, 6, 3, _w, _t).put(_l - 1, 6, 4, 1, 2, 3, _w, _t).put(_r + 1, 6, 4, 1, 2, 3, _w, _t);
    else _c.put(_l - 1, 4, 4, 1, 4, 4, _w, _t).put(_r + 1, 4, 4, 1, 4, 4, _w, _t);
    switch (_plays)
    {
        case "guitar":
            _c.put(4, 2, 8, 6, 4, 2, #e02030).put(5, 3, 9, 3, 2, 1, #fff0e0).put(10, 5, 8, 2, 1, 1, #d8a060).put(12, 6, 8, 2, 1, 1, #d8a060).put(14, 7, 8, 2, 1, 1, #d8a060).put(16, 8, 8, 2, 2, 1, #30202c);
            break;
        case "bass":
            _c.put(3, 1, 8, 6, 5, 2, #2060d0).put(4, 2, 9, 4, 3, 1, #e8f0ff).put(8, 5, 8, 2, 1, 1, #e0b070).put(10, 6, 8, 2, 1, 1, #e0b070).put(12, 7, 8, 2, 1, 1, #e0b070).put(14, 8, 8, 2, 1, 1, #e0b070).put(16, 9, 8, 2, 2, 1, #30202c);
            break;
        case "keys":
            _c.put(1, 4, 8, 16, 1, 2, #282434).put(1, 5, 8, 16, 1, 2, _white).put(2, 0, 9, 1, 4, 1, #8890a8).put(15, 0, 9, 1, 4, 1, #8890a8);
            for (var _i = 0; _i < 8; _i++) if (_i mod 4 != 3) _c.put(2 + _i * 2, 5, 8, 1, 1, 1, _black);
            break;
        case "drums":
            _c.put(5, 0, 8, 8, 5, 2, #d02860).put(6, 1, 9, 6, 4, 1, #f6ecd8).put(8, 2, 9, 2, 2, 1, #d02860).put(5, 5, 8, 8, 1, 2, #f6ecd8);
            _c.put(0, 0, 8, 1, 8, 1, #8890a8).put(17, 0, 8, 1, 8, 1, #8890a8).put(0, 8, 7, 3, 1, 3, #ffd040).put(15, 8, 7, 3, 1, 3, #ffd040);
            break;
        case "horn":
            _c.put(8, 5, 8, 2, 2, 1, #ffc830).put(8, 4, 9, 2, 2, 1, #ffc830).put(6, 1, 9, 6, 3, 1, #ffc830).put(7, 2, 9, 4, 1, 1, #a06010);
            break;
    }
    return _c.build();
}

// --------------------------------------------------------------------------------------------------------------------------- the camera

/// Draws models with shd_ct_voxel
function CtStage() constructor
{
    shader = shd_ct_voxel;
    at = {};
    flip = os_type == os_windows && os_browser == browser_not_a_browser ? 1 : -1;
    static set = function(_name, _a, _b = 0, _c = 0, _d = 0)
    {
        if (!variable_struct_exists(at, _name)) at[$ _name] = shader_get_uniform(shader, _name);
        shader_set_uniform_f(at[$ _name], _a, _b, _c, _d);
    };
    static set3 = function(_name, _v)
    {
        if (!variable_struct_exists(at, _name)) at[$ _name] = shader_get_uniform(shader, _name);
        shader_set_uniform_f(at[$ _name], _v[0], _v[1], _v[2]);
    };
    static set_list = function(_name, _list)
    {
        if (!variable_struct_exists(at, _name)) at[$ _name] = shader_get_uniform(shader, _name);
        shader_set_uniform_f_array(at[$ _name], _list);
    };
    static unit = function(_v)
    {
        var _l = sqrt(_v[0] * _v[0] + _v[1] * _v[1] + _v[2] * _v[2]);
        return [_v[0] / _l, _v[1] / _l, _v[2] / _l];
    };
    static cross = function(_a, _b) { return [_a[1] * _b[2] - _a[2] * _b[1], _a[2] * _b[0] - _a[0] * _b[2], _a[0] * _b[1] - _a[1] * _b[0]]; };
    /// _long: 1 = 90 degrees from top to bottom, 2 = nearer
    static camera = function(_eye, _look, _long, _near, _far, _roll = 0)
    {
        var _f = unit([_look[0] - _eye[0], _look[1] - _eye[1], _look[2] - _eye[2]]), _r = unit(cross(_f, [_roll, 1, 0])), _u = cross(_r, _f);
        set("u_eye", _eye[0], _eye[1], _eye[2], 0);
        set3("u_right", _r);
        set3("u_up", _u);
        set3("u_ahead", _f);
        set("u_lens", _long * 9 / 16, _long * flip, _near, _far);
        set("u_mirror", 1);
    };
    /// The sun's picture of a place, for the shadows
    static sun = function(_middle, _to_sun, _size, _deep)
    {
        var _f = [-_to_sun[0], -_to_sun[1], -_to_sun[2]], _r = unit(cross(_f, [0, 1, 0])), _u = cross(_r, _f);
        set3("u_sun_at", _middle);
        set3("u_sun_right", _r);
        set3("u_sun_up", _u);
        set3("u_sun_ahead", _f);
        set3("u_sun_lens", [1 / _size, 1 / _size, 1 / _deep]);
        return { at: _middle, right: _r, up: _u, ahead: _f, size: _size, deep: _deep };
    };
    /// The camera stands where the sun is
    static as_sun = function(_s)
    {
        set("u_eye", _s.at[0], _s.at[1], _s.at[2], 1);
        set3("u_right", _s.right);
        set3("u_up", _s.up);
        set3("u_ahead", _s.ahead);
        set("u_lens", 1 / _s.size, flip / _s.size, 1 / _s.deep, 0);
        set("u_mirror", 1);
    };
    static place = function(_x, _y, _z, _scale, _turn = 0, _flat = 1, _lean = 0)
    {
        set("u_place", _x, _y, _z, _scale);
        set("u_turn", dcos(_turn), dsin(_turn), _flat, _lean);
    };
    static tint = function(_color, _glow = 0) { set("u_tint", color_get_red(_color) / 255, color_get_green(_color) / 255, color_get_blue(_color) / 255, _glow); };
    static draw = function(_model) { vertex_submit(_model, pr_trianglelist, -1); };
}

/// One flat side: four places, in rows. _extra: what the shader gets there
function ct_flat(_p, _extra, _n = [0, 1, 0], _alpha = 1)
{
    var _to = vertex_create_buffer(), _order = [0, 1, 2, 2, 1, 3];
    vertex_begin(_to, ct_format());
    for (var _i = 0; _i < 6; _i++)
    {
        var _k = _order[_i], _a = _p[_k], _e = _extra[_k];
        vertex_position_3d(_to, _a[0], _a[1], _a[2]);
        vertex_normal(_to, _n[0], _n[1], _n[2]);
        vertex_color(_to, c_white, _alpha);
        vertex_texcoord(_to, _e[0], _e[1]);
    }
    vertex_end(_to);
    vertex_freeze(_to);
    return _to;
}

/// Adds the glow of its lights to a picture
function CtGlow() constructor
{
    parts = [-1, -1, -1];
    static paint = function(_from, _to, _w, _h, _job, _a, _b, _c, _sx, _sy)
    {
        surface_set_target(_to);
        shader_set(shd_ct_glow);
        shader_set_uniform_f(shader_get_uniform(shd_ct_glow, "u_job"), _job, _a, _b, _c);
        shader_set_uniform_f(shader_get_uniform(shd_ct_glow, "u_step"), _sx, _sy);
        if (_job == 2)
        {
            texture_set_stage(shader_get_sampler_index(shd_ct_glow, "u_soft"), surface_get_texture(parts[0]));
            gpu_set_tex_filter_ext(shader_get_sampler_index(shd_ct_glow, "u_soft"), true);
        }
        draw_surface_stretched(_from, 0, 0, _w, _h);
        shader_reset();
        surface_reset_target();
    };
    /// Returns the finished picture
    static add = function(_from, _strong, _dark, _time)
    {
        var _w = surface_get_width(_from), _h = surface_get_height(_from), _sw = max(16, _w div 4), _sh = max(16, _h div 4);
        for (var _i = 0; _i < 3; _i++)
        {
            var _iw = _i < 2 ? _sw : _w, _ih = _i < 2 ? _sh : _h;
            if (surface_exists(parts[_i]) && surface_get_width(parts[_i]) != _iw) surface_free(parts[_i]);
            if (!surface_exists(parts[_i])) parts[_i] = surface_create(_iw, _ih);
        }
        gpu_set_blendenable(false);
        gpu_set_tex_filter(true);
        paint(_from, parts[0], _sw, _sh, 0, 0, 0, 0, 0, 0);
        for (var _i = 0; _i < 2; _i++)
        {
            var _k = (1 + _i * 1.6) * _sh / 270;
            paint(parts[0], parts[1], _sw, _sh, 1, 0, 0, 0, _k * 1.5 / _sw, 0);
            paint(parts[1], parts[0], _sw, _sh, 1, 0, 0, 0, 0, _k * 1.5 / _sh);
        }
        paint(_from, parts[2], _w, _h, 2, _strong, frac(_time), _dark, 0, 0);
        gpu_set_tex_filter(false);
        gpu_set_blendenable(true);
        return parts[2];
    };
    static free = function() { for (var _i = 0; _i < 3; _i++) if (surface_exists(parts[_i])) surface_free(parts[_i]); };
}
function ct_ease(_t) { _t = clamp(_t, 0, 1); return _t * _t * (3 - 2 * _t); }
