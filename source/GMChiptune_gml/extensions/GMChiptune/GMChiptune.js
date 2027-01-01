/* GMChiptune for HTML5: the C++ of the native platforms compiled to WebAssembly, plus this glue.
 * Made by tools/web/make_web.py: edit tools/web/bridge.js or the C++ sources, not GMChiptune.js.
 *
 * There are no threads here: sound is worked out on the game's own thread.
 *
 * GameMaker's functions pass numbers, strings, and ArrayBuffers (buffer_get_address). Numbers go straight in. Arguments
 * packed by extgen are copied into WebAssembly's memory, results out of it. For the game's own buffers the C++ says which
 * bytes it reads and writes (gmct_reading, gmct_written).
 *
 * libgme (LGPL-2.1) is NOT in this file: it is its own WebAssembly module, in GMChiptune_libgme.js, with its own memory.
 * GMChiptune's module calls it through the ctb_* functions (src/core/ct_gme.h); the code below passes each call over and
 * copies the bytes it points to. To use another build of libgme, replace GMChiptune_libgme.js (see the README).
 */
var GMChiptune_wasm = (function () {
    'use strict';
    var RET = 1024; // bytes copied back for a returned struct: more than the largest one
    var E = null, u8 = null, dv = null, error = '';
    var events = 0, eventsSize = 0;
    var args = 0, argsSize = 0, ret = 0, texts = [];
    var rate = 0, pool = [], queued = 0; // [address, capacity, ArrayBuffer, size] for each buffer of the coming call
    var enc = new TextEncoder(), dec = new TextDecoder('utf-8');

    function mem() {
        if (u8 === null || u8.buffer !== E.memory.buffer) { u8 = new Uint8Array(E.memory.buffer); dv = new DataView(E.memory.buffer); }
        return u8;
    }
    function find(p) {
        for (var i = 0; i < queued; i++) { var r = pool[i]; if (p >= r[0] && p <= r[0] + r[3]) return r; }
        return null;
    }
    function string(p) {
        var m = mem(), e = p;
        while (m[e] !== 0) e++;
        return e === p ? '' : dec.decode(m.subarray(p, e));
    }
    // <shared> (make_web.py copies this part into GMChiptune_libgme.js too)
    // What a module needs from JavaScript
    function runtime(memory, hooks, who) {
        var dec = new TextDecoder('utf-8');
        function clock() { return typeof performance !== 'undefined' ? performance.now() : Date.now(); }
        var known = {
            emscripten_get_now: clock,
            clock_time_get: function (id, precision, out) { new DataView(memory()).setBigUint64(out, BigInt(Math.round(clock() * 1e6)), true); return 0; },
            fd_write: function (fd, iov, n, out) {
                var m = memory(), dv = new DataView(m), s = '', total = 0;
                for (var i = 0; i < n; i++) { var p = dv.getUint32(iov + i * 8, true), l = dv.getUint32(iov + i * 8 + 4, true); s += dec.decode(new Uint8Array(m, p, l)); total += l; }
                dv.setUint32(out, total, true); if (s.trim() !== '') console.log(who + ': ' + s); return 0;
            },
            proc_exit: function (c) { throw new Error(who + ': the WebAssembly module stopped with code ' + c); }
        };
        for (var k in hooks) known[k] = hooks[k];
        // Everything else the C library names (files, environment...) is never used: 52 is "not supported"
        return function (module) {
            var o = {};
            WebAssembly.Module.imports(module).forEach(function (i) {
                if (!o[i.module]) o[i.module] = {};
                if (i.kind === 'function') o[i.module][i.name] = known[i.name] || function () { return 52; };
            });
            return o;
        };
    }
    // </shared>
    // libgme's module (GMChiptune_libgme.js): each ctb_* call of GMChiptune's module goes over, with the bytes it points to
    function lib() { return typeof GMChiptune_libgme !== 'undefined' && GMChiptune_libgme.ready() ? GMChiptune_libgme.exports() : null; }
    var scratch = 0, scratchSize = 0;
    function lbuf(X, n) { // memory in libgme's module for one call
        if (n > scratchSize || scratch === 0) { if (scratch) X.free(scratch); scratchSize = Math.max(n, 65536); scratch = X.malloc(scratchSize); }
        return scratch;
    }
    function toLib(X, p, n, at) { new Uint8Array(X.memory.buffer).set(mem().subarray(p, p + n), at); }
    function fromLib(X, at, n, p) { mem().set(new Uint8Array(X.memory.buffer, at, n), p); }
    function copyIn(X, p, n, f) { // a file: its own memory there for the call
        var a = X.malloc(Math.max(n, 1));
        if (!a) return 0;
        try { toLib(X, p, n, a); return f(a); } finally { X.free(a); }
    }
    function ctb(hooks) {
        var plain = ['ctb_delete', 'ctb_track_count', 'ctb_voice_count', 'ctb_start', 'ctb_seek_scaled', 'ctb_tell_scaled', 'ctb_ended',
            'ctb_set_fade', 'ctb_set_tempo', 'ctb_mute', 'ctb_set_stereo', 'ctb_ignore_silence', 'ctb_set_eq', 'ctb_accuracy', 'ctb_autoload'];
        plain.forEach(function (name) {
            hooks[name] = function (a, b, c) { var X = lib(); return X === null ? -1 : X[name](a, b, c); };
        });
        hooks.ctb_open = function (data, size, rate) { var X = lib(); return X === null ? 0 : copyIn(X, data, size, function (a) { return X.ctb_open(a, size, rate); }); };
        hooks.ctb_load_m3u = function (h, data, size) { var X = lib(); return X === null ? -1 : copyIn(X, data, size, function (a) { return X.ctb_load_m3u(h, a, size); }); };
        hooks.ctb_info = function (h, track, out) {
            var X = lib(); if (X === null) return -1;
            var s = lbuf(X, 20), r = X.ctb_info(h, track, s); fromLib(X, s, 20, out); return r;
        };
        hooks.ctb_play = function (h, out, samples) {
            var X = lib(); if (X === null) return -1;
            var s = lbuf(X, samples * 2), r = X.ctb_play(h, s, samples); fromLib(X, s, samples * 2, out); return r;
        };
        hooks.ctb_get_eq = function (h, out) {
            var X = lib(); if (X === null) return;
            var s = lbuf(X, 16); X.ctb_get_eq(h, s); fromLib(X, s, 16, out);
        };
        hooks.ctb_identify = function (header, out, cap) {
            var X = lib(); if (X === null) { if (cap > 0) mem()[out] = 0; return 0; }
            var s = lbuf(X, 4 + cap); toLib(X, header, 4, s);
            var n = X.ctb_identify(s, s + 4, cap); fromLib(X, s + 4, Math.min(n + 1, cap), out); return n;
        };
        hooks.ctb_text = function (kind, h, index, out, cap) {
            var X = lib();
            if (X === null) { // libgme's module is missing or did not start
                var b = enc.encode(kind === 0 ? 'libgme is not loaded (GMChiptune_libgme.js)' : '').subarray(0, Math.max(cap - 1, 0));
                mem().set(b, out); mem()[out + b.length] = 0; return b.length;
            }
            var s = lbuf(X, cap), n = X.ctb_text(kind, h, index, s, cap); fromLib(X, s, Math.min(n + 1, cap), out); return n;
        };
        return hooks;
    }
    var imports = runtime(function () { return E.memory.buffer; }, ctb({
        gmct_rate: function () {
            if (rate === 0) {
                rate = 48000;
                try { // GameMaker's own context has the same rate: the one of the device
                    var C = window.AudioContext || window.webkitAudioContext, c = new C();
                    if (c.sampleRate >= 22050 && c.sampleRate <= 48000) rate = c.sampleRate; // a queue takes no more
                    c.close();
                } catch (e) { }
            }
            return rate;
        },
        gmct_reading: function (p, n) { var r = find(p); if (r) mem().set(new Uint8Array(r[2], p - r[0], n), p); },
        gmct_written: function (p, n) { var r = find(p); if (r) new Uint8Array(r[2], p - r[0], n).set(mem().subarray(p, p + n)); },
        emscripten_notify_memory_growth: function () { u8 = null; }
    }), 'GMChiptune');
    function start(instance) {
        E = instance.exports;
        if (E._initialize) E._initialize();
        ret = E.malloc(8192);
    }
    // <shared>
    function bytes(b64) {
        var s = atob(b64), b = new Uint8Array(s.length);
        for (var i = 0; i < s.length; i++) b[i] = s.charCodeAt(i);
        return b;
    }
    // Raw deflate (RFC 1951). The browser's own DecompressionStream can't be waited for, and the game starts right away
    function inflate(src, size) {
        var out = new Uint8Array(size), o = 0, i = 0, hold = 0, have = 0;
        function bits(n) {
            while (have < n) { hold |= src[i++] << have; have += 8; }
            var v = hold & ((1 << n) - 1);
            hold >>>= n; have -= n;
            return v;
        }
        function tree(lengths) {
            var count = new Uint16Array(16), next = new Uint16Array(16), symbols = new Uint16Array(lengths.length), k;
            for (k = 0; k < lengths.length; k++) count[lengths[k]]++;
            count[0] = 0;
            for (k = 1; k < 16; k++) next[k] = next[k - 1] + count[k - 1];
            for (k = 0; k < lengths.length; k++) if (lengths[k]) symbols[next[lengths[k]]++] = k;
            return { count: count, symbols: symbols };
        }
        function symbol(t) {
            var code = 0, first = 0, index = 0;
            for (var n = 1; n < 16; n++) {
                if (have === 0) { hold = src[i++]; have = 8; }
                code |= hold & 1; hold >>>= 1; have--;
                var c = t.count[n];
                if (code - c < first) return t.symbols[index + code - first];
                index += c; first = (first + c) << 1; code <<= 1;
            }
            throw new Error('damaged data');
        }
        var lenBase = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258];
        var lenBits = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0];
        var order = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15];
        var last, type, lit, dist, k;
        do {
            last = bits(1); type = bits(2);
            if (type === 0) {
                hold = have = 0;
                var n = src[i] | src[i + 1] << 8; i += 4;
                out.set(src.subarray(i, i + n), o); o += n; i += n;
                continue;
            }
            if (type === 1) {
                var f = new Uint8Array(288);
                f.fill(8, 0, 144); f.fill(9, 144, 256); f.fill(7, 256, 280); f.fill(8, 280, 288);
                lit = tree(f); dist = tree(new Uint8Array(30).fill(5));
            } else {
                var nl = bits(5) + 257, nd = bits(5) + 1, nc = bits(4) + 4, cl = new Uint8Array(19), all = new Uint8Array(nl + nd);
                for (k = 0; k < nc; k++) cl[order[k]] = bits(3);
                var ct = tree(cl);
                for (k = 0; k < nl + nd;) {
                    var s = symbol(ct);
                    if (s < 16) all[k++] = s;
                    else { var v = s === 16 ? all[k - 1] : 0, r = s === 16 ? 3 + bits(2) : s === 17 ? 3 + bits(3) : 11 + bits(7); while (r--) all[k++] = v; }
                }
                lit = tree(all.subarray(0, nl)); dist = tree(all.subarray(nl));
            }
            for (;;) {
                var y = symbol(lit);
                if (y < 256) { out[o++] = y; continue; }
                if (y === 256) break;
                var len = lenBase[y - 257] + bits(lenBits[y - 257]), d = symbol(dist);
                var eb = d < 4 ? 0 : (d >> 1) - 1, back = d < 4 ? d + 1 : ((2 + (d & 1)) << eb) + 1 + bits(eb);
                while (len--) { out[o] = out[o - back]; o++; }
            }
        } while (!last);
        if (o !== size) throw new Error('damaged data');
        return out;
    }
    // </shared>
    function failed(e) { error = String(e); console.error('GMChiptune: WebAssembly did not start (' + error + '). It needs a browser of 2023 or later.'); }
    function load(b64, size) {
        if (typeof WebAssembly === 'undefined') { failed('no WebAssembly'); return; }
        var code;
        try { code = inflate(bytes(b64), size); } catch (e) { failed(e); return; }
        try {
            var m = new WebAssembly.Module(code);
            start(new WebAssembly.Instance(m, imports(m)));
        } catch (e) {
            // Some browsers refuse to compile on the main thread: chiptune_is_ready() turns true a moment later
            WebAssembly.compile(code).then(function (m) { return WebAssembly.instantiate(m, imports(m)).then(start); }).catch(failed);
        }
    }

    return {
        load: load,
        // GameMaker's numbers; an instance id or another reference is an object here: { type, value }
        num: function (v) { return typeof v === 'number' ? v : v !== null && typeof v === 'object' && typeof v.value === 'number' ? v.value : Number(v); },
        ready: function () { return E !== null && lib() !== null; },
        exports: function () { return E; },
        queue: function (ab, size) {
            if (E === null) return 0;
            size = Math.min(size, ab.byteLength);
            var r = pool[queued];
            if (!r) r = pool[queued] = [0, 0, null, 0];
            if (r[1] < size || r[0] === 0) {
                if (r[0]) E.free(r[0]);
                r[1] = Math.max(size + (size >> 1), 4096);
                r[0] = E.malloc(r[1]);
            }
            r[2] = ab; r[3] = size;
            queued++;
            E.__EXT_NATIVE__GMChiptune_queue_buffer(r[0], size);
            return 1;
        },
        // f(args, length[, result, length]): a packed call
        packed: function (f, ab, n, rab, rn) {
            if (argsSize < n || args === 0) { if (args) E.free(args); argsSize = Math.max(n * 2, 4096); args = E.malloc(argsSize); }
            mem().set(new Uint8Array(ab, 0, n), args);
            try {
                var v = rab ? f(args, n, ret, rn) : f(args, n);
                if (rab) this.result(rab, rn);
                return v;
            } finally {
                while (queued > 0) pool[--queued][2] = null;
            }
        },
        // the callbacks that wait: n bytes, or less than 0 when they need a larger buffer
        events: function (ab, size) {
            if (E === null) return 0;
            if (size > eventsSize) { if (events) E.free(events); eventsSize = size; events = E.malloc(size); }
            var n = E.__EXT_NATIVE__GMChiptune_invocation_handler(events, size);
            if (n > 0) new Uint8Array(ab, 0, n).set(mem().subarray(events, events + n));
            return n;
        },
        ret: function () { return ret; },
        result: function (ab, n) { n = Math.min(n, RET, ab.byteLength); new Uint8Array(ab, 0, n).set(mem().subarray(ret, ret + n)); },
        string: string,
        // k: which argument it is. Each has memory of its own, so one call can take several texts
        text: function (s, k) {
            var b = enc.encode(s === undefined || s === null ? '' : String(s)), x = texts[k] || (texts[k] = { p: 0, size: 0 });
            if (x.size <= b.length) { if (x.p) E.free(x.p); x.size = b.length * 2 + 64; x.p = E.malloc(x.size); }
            var m = mem(); m.set(b, x.p); m[x.p + b.length] = 0;
            return x.p;
        }
    };
})();

// Two faults of GameMaker's HTML5 runner (seen in 2024.14, and in the source of 2026.1) put right, for every sound of audio_create_buffer_sound:
// 1. The sound made after an audio_free_buffer_sound is silent. It gets the number of a playing sound (300000 and more) in place of its own
//    (100000 and more), and its samples are stored under that number, where nobody looks. It can't be freed either: after 128 such there are no
//    more sounds. Here the samples go to the first place without any, and the sound gets that place's number.
// 2. 16-bit samples are read as v / 32768 - 1: the sound is moved down by 1 and its lower half is cut off. Here 1 is added.
// A runner without these faults is left alone.
(function () {
    var mark = '__gm_buffer_sounds_fixed', text = 'audio_create_buffer_sound - ' + 'unhandled _bufferFormat'; // in two parts: this script must not find itself
    if (window[mark]) return; // another extension did it
    window[mark] = true;
    function find(fits) { // the runner's names are different in every game
        var names = Object.getOwnPropertyNames(window);
        for (var i = 0; i < names.length; i++) {
            var p = Object.getOwnPropertyDescriptor(window, names[i]);
            if (p && p.writable && p.value && fits(p.value)) return names[i];
        }
        return null;
    }
    function lost(what) {
        console.warn('Buffer sounds: ' + what + ' was not found in GameMaker\'s script (is it wrapped or changed by another tool?). '
            + 'Sounds made after audio_free_buffer_sound can be silent, and 16-bit ones distorted.');
    }
    var name = find(function (v) { return typeof v === 'function' && v.length === 6 && Function.prototype.toString.call(v).indexOf(text) >= 0; });
    if (name === null) { lost('audio_create_buffer_sound'); return; }
    var create = window[name], sounds = null, moved = 0; // moved: 1 = this runner has fault 2, -1 = it has not, 0 = not known yet
    function up(b) {
        var c, i, d, low = 0, high = -2;
        if (moved === 0) {
            for (c = 0; c < b.numberOfChannels; c++) for (d = b.getChannelData(c), i = 0; i < d.length; i++) { if (d[i] < low) low = d[i]; if (d[i] > high) high = d[i]; }
            if (high >= 0) moved = -1; else if (low < -1) moved = 1; // from -1 to below 0 can be both: more likely silence moved down
        }
        if (moved >= 0) for (c = 0; c < b.numberOfChannels; c++) for (d = b.getChannelData(c), i = 0; i < d.length; i++) d[i] += 1;
    }
    window[name] = function (buffer, format) {
        var Real = window.AudioBuffer, made = null, id;
        window.AudioBuffer = function (options) { return made = new Real(options); };
        window.AudioBuffer.prototype = Real.prototype;
        try { id = create.apply(this, arguments); } finally { window.AudioBuffer = Real; }
        if (made === null) return id;
        if (id >= 300000) {
            var at = id - 100000, i = 0, list = sounds === null ? find(function (v) { return Array.isArray(v) && v[at] && v[at].buffer === made; }) : '';
            if (list === null) { window[name] = create; lost('the list of sounds'); return id; }
            if (list !== '') sounds = window[list];
            while (i < at && sounds[i]) i++;
            if (i < at) { sounds[i] = sounds[at]; delete sounds[at]; }
            id = 100000 + i;
        }
        if (Number(format) === 4) up(made); // buffer_s16
        return id;
    };
})();

function __EXT_NATIVE__GMChiptune_queue_buffer(b, n) { return GMChiptune_wasm.queue(b, n); }
function __EXT_NATIVE__chiptune_get_version() { if (!GMChiptune_wasm.ready()) return ''; return GMChiptune_wasm.string(GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_get_version()); }
function __EXT_NATIVE__chiptune_library_version() { if (!GMChiptune_wasm.ready()) return ''; return GMChiptune_wasm.string(GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_library_version()); }
function __EXT_NATIVE__chiptune_is_ready() { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_is_ready(); }
function __EXT_NATIVE__chiptune_preferred_rate() { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_preferred_rate(); }
function __EXT_NATIVE__chiptune_last_error() { if (!GMChiptune_wasm.ready()) return ''; return GMChiptune_wasm.string(GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_last_error()); }
function __EXT_NATIVE__chiptune_extensions() { if (!GMChiptune_wasm.ready()) return ''; return GMChiptune_wasm.string(GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_extensions()); }
function __EXT_NATIVE__chiptune_shutdown() { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_shutdown(); }
function __EXT_NATIVE__chiptune_probe(b, n) { var e = GMChiptune_wasm.ready() ? GMChiptune_wasm.exports() : null; return e === null ? '' : GMChiptune_wasm.string(GMChiptune_wasm.packed(e.__EXT_NATIVE__chiptune_probe, b, n)); }
function __EXT_NATIVE__chiptune_load_buffer(b, n) { var e = GMChiptune_wasm.ready() ? GMChiptune_wasm.exports() : null; return e === null ? 0 : GMChiptune_wasm.packed(e.__EXT_NATIVE__chiptune_load_buffer, b, n); }
function __EXT_NATIVE__chiptune_load_playlist(b, n) { var e = GMChiptune_wasm.ready() ? GMChiptune_wasm.exports() : null; return e === null ? 0 : GMChiptune_wasm.packed(e.__EXT_NATIVE__chiptune_load_playlist, b, n); }
function __EXT_NATIVE__chiptune_free(a) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_free(GMChiptune_wasm.num(a)); }
function __EXT_NATIVE__chiptune_exists(a) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_exists(GMChiptune_wasm.num(a)); }
function __EXT_NATIVE__chiptune_count() { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_count(); }
function __EXT_NATIVE__chiptune_track_count(a) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_track_count(GMChiptune_wasm.num(a)); }
function __EXT_NATIVE__chiptune_get_info(b, n, r, m) { var e = GMChiptune_wasm.ready() ? GMChiptune_wasm.exports() : null; return e === null ? 0 : GMChiptune_wasm.packed(e.__EXT_NATIVE__chiptune_get_info, b, n, r, m); }
function __EXT_NATIVE__chiptune_get_warning(a) { if (!GMChiptune_wasm.ready()) return ''; return GMChiptune_wasm.string(GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_get_warning(GMChiptune_wasm.num(a))); }
function __EXT_NATIVE__chiptune_start_track(a, b) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_start_track(GMChiptune_wasm.num(a), GMChiptune_wasm.num(b)); }
function __EXT_NATIVE__chiptune_get_track(a) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_get_track(GMChiptune_wasm.num(a)); }
function __EXT_NATIVE__chiptune_set_option(a, b, c) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_set_option(GMChiptune_wasm.num(a), GMChiptune_wasm.num(b), GMChiptune_wasm.num(c)); }
function __EXT_NATIVE__chiptune_get_option(a, b) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_get_option(GMChiptune_wasm.num(a), GMChiptune_wasm.num(b)); }
function __EXT_NATIVE__chiptune_set_fade(a, b, c) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_set_fade(GMChiptune_wasm.num(a), GMChiptune_wasm.num(b), GMChiptune_wasm.num(c)); }
function __EXT_NATIVE__chiptune_render(b, n) { var e = GMChiptune_wasm.ready() ? GMChiptune_wasm.exports() : null; return e === null ? 0 : GMChiptune_wasm.packed(e.__EXT_NATIVE__chiptune_render, b, n); }
function __EXT_NATIVE__chiptune_sync(a, b) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_sync(GMChiptune_wasm.num(a), GMChiptune_wasm.num(b)); }
function __EXT_NATIVE__chiptune_drop_pending(a) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_drop_pending(GMChiptune_wasm.num(a)); }
function __EXT_NATIVE__chiptune_get_state(a, b, c) { if (!GMChiptune_wasm.ready()) return 0; var v = GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_get_state(GMChiptune_wasm.num(a), GMChiptune_wasm.ret(), c); GMChiptune_wasm.result(b, c); return v; }
function __EXT_NATIVE__chiptune_is_finished(a) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_is_finished(GMChiptune_wasm.num(a)); }
function __EXT_NATIVE__chiptune_get_rendered(a) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_get_rendered(GMChiptune_wasm.num(a)); }
function __EXT_NATIVE__chiptune_seek(a, b) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_seek(GMChiptune_wasm.num(a), GMChiptune_wasm.num(b)); }
function __EXT_NATIVE__chiptune_voice_count(a) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_voice_count(GMChiptune_wasm.num(a)); }
function __EXT_NATIVE__chiptune_voice_name(a, b) { if (!GMChiptune_wasm.ready()) return ''; return GMChiptune_wasm.string(GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_voice_name(GMChiptune_wasm.num(a), GMChiptune_wasm.num(b))); }
function __EXT_NATIVE__chiptune_voice_mute(a, b, c) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_voice_mute(GMChiptune_wasm.num(a), GMChiptune_wasm.num(b), GMChiptune_wasm.num(c)); }
function __EXT_NATIVE__chiptune_voice_is_muted(a, b) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_voice_is_muted(GMChiptune_wasm.num(a), GMChiptune_wasm.num(b)); }
function __EXT_NATIVE__chiptune_set_mute_mask(a, b) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_set_mute_mask(GMChiptune_wasm.num(a), GMChiptune_wasm.num(b)); }
function __EXT_NATIVE__chiptune_get_mute_mask(a) { if (!GMChiptune_wasm.ready()) return 0; return GMChiptune_wasm.exports().__EXT_NATIVE__chiptune_get_mute_mask(GMChiptune_wasm.num(a)); }

GMChiptune_wasm.load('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', 57564);
