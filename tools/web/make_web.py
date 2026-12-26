"""Makes extensions/GMChiptune/GMChiptune.js: the WebAssembly module (deflated, base64), tools/web/bridge.js and one function per export.

    python tools/web/make_web.py <GMChiptune.wasm>   writes GMChiptune.js (tools/web/build_wasm.sh calls it)
    python tools/web/make_web.py --libgme <libgme.wasm>  makes GMChiptune_libgme.js: libgme's own module (any libgme build
                                                   that exports the ctb_* functions of src/core/ct_gme.h, malloc and free)
    python tools/web/make_web.py --yy              puts GMChiptune.js back into GMChiptune.yy (extgen's output has no HTML5)
"""
import base64, gzip, pathlib, re, sys, zlib

ROOT = pathlib.Path(__file__).resolve().parents[2]
EXT = ROOT / 'source/GMChiptune_gml/extensions/GMChiptune'


def exports():
    text = (EXT / 'source/code_gen/native/GMChiptuneInternal_exports.h').read_text(encoding='utf-8')
    for ret, name, params in re.findall(r'^GMEXPORT (double|char\*) (__EXT_NATIVE__\w+)\((.*?)\);', text, re.M):
        params = [p.strip().rsplit(' ', 1) for p in params.split(',') if p.strip()]
        yield ret, name, [(t, n) for t, n in params]


def function(ret, name, params):
    if name.endswith('_queue_buffer'):
        return f'function {name}(b, n) {{ return GMChiptune_wasm.queue(b, n); }}'
    if name.endswith('_invocation_handler'):
        return f'function {name}(b, n) {{ return GMChiptune_wasm.events(b, n); }}'
    names = [n for _, n in params]
    none = "''" if ret == 'char*' else '0'
    if names[:1] == ['__arg_buffer']:
        sig = 'b, n, r, m' if '__ret_buffer' in names else 'b, n'
        call = f'GMChiptune_wasm.packed(e.{name}, {sig})'
        if ret == 'char*':  # a text comes back: read it out of the module's memory
            call = f'GMChiptune_wasm.string({call})'
        return f'function {name}({sig}) {{ var e = GMChiptune_wasm.ready() ? GMChiptune_wasm.exports() : null; return e === null ? {none} : {call}; }}'
    has_ret = '__ret_buffer' in names
    js, call = [], []
    for i, (t, n) in enumerate(params):
        v = chr(97 + i)
        js.append(v)
        call.append('GMChiptune_wasm.ret()' if n == '__ret_buffer' else f'GMChiptune_wasm.text({v}, {i})' if t == 'char*' else v if n.startswith('__ret') else f'GMChiptune_wasm.num({v})')
    expr = f'GMChiptune_wasm.exports().{name}({", ".join(call)})'
    if ret == 'char*':
        expr = f'GMChiptune_wasm.string({expr})'
    if has_ret:
        body = f'var v = {expr}; GMChiptune_wasm.result({js[-2]}, {js[-1]}); return v;'
    else:
        body = f'return {expr};'
    return f'function {name}({", ".join(js)}) {{ if (!GMChiptune_wasm.ready()) return {none}; {body} }}'


def imports(data):
    """The names that the module wants from outside"""
    def number(at):
        value = shift = 0
        while True:
            b = data[at]
            value |= (b & 127) << shift
            at, shift = at + 1, shift + 7
            if b < 128:
                return value, at

    def name(at):
        n, at = number(at)
        return data[at:at + n].decode(), at + n
    at = 8
    while at < len(data):
        kind, at = data[at], at + 1
        size, at = number(at)
        if kind == 2:
            count, i = number(at)
            for _ in range(count):
                module, i = name(i)
                field, i = name(i)
                assert data[i] == 0, 'only functions are expected'
                _, i = number(i + 1)
                yield module, field
            return
        at += size


def make(wasm):
    data = pathlib.Path(wasm).read_bytes()
    out = (ROOT / 'tools/web/bridge.js').read_text(encoding='utf-8')
    missing = [f for m, f in imports(data) if m == 'env' and not re.search(r'\b' + re.escape(f) + r'\b', out)]
    if missing:
        sys.exit('the module wants functions that are nowhere: ' + ', '.join(missing))
    out += '\n'.join(function(*e) for e in exports())
    packer = zlib.compressobj(9, zlib.DEFLATED, -15)
    packed = packer.compress(data) + packer.flush()
    out += "\n\nGMChiptune_wasm.load('" + base64.b64encode(packed).decode() + f"', {len(data)});\n"
    (EXT / 'GMChiptune.js').write_text(out, encoding='utf-8', newline='\n')
    print(f'GMChiptune.js: {len(out) / 1024:.0f} KB, {len(gzip.compress(out.encode(), 9)) / 1024:.0f} KB gzipped '
          f'(wasm alone {len(data) / 1024:.0f} KB, {len(gzip.compress(data, 9)) / 1024:.0f} KB gzipped)')


def yy():
    path = EXT / 'GMChiptune.yy'
    text = path.read_text(encoding='utf-8')
    if '"GMChiptune.js"' in text:
        return
    entry = '''
        {
          "$GMProxyFile": "",
          "%Name": "GMChiptune.js",
          "name": "GMChiptune.js",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 5
        },'''
    assert '"ProxyFiles": [' in text
    path.write_text(text.replace('"ProxyFiles": [', '"ProxyFiles": [' + entry, 1), encoding='utf-8', newline='\n')
    print('GMChiptune.js added to GMChiptune.yy')


LIBGME_HEAD = """/* libgme (Game_Music_Emu) for GMChiptune in browsers: libgme compiled to WebAssembly as its own module, with its own memory.
 * libgme: Copyright (C) 2003-2009 Shay Green and its contributors, LGPL-2.1-or-later (see LICENSE-THIRD-PARTY.txt; the Nuked
 * OPN2 core: Copyright (C) 2017-2018 Alexey Khokholov (Nuke.YKT), LGPL-2.1-or-later). Its source code is in
 * extensions/GMChiptune/source/third_party/libgme, with src/core/ct_gme_native.cpp (MIT), which is compiled in with it.
 *
 * You may replace this file with another build of libgme: compile libgme and ct_gme_native.cpp to a WebAssembly module as
 * tools/web/build_wasm.sh does (ONLY=libgme), then run: python tools/web/make_web.py --libgme libgme.wasm
 * GMChiptune.js uses only the ctb_* functions, malloc, free and memory that this module exports.
 */
var GMChiptune_libgme = (function () {
    'use strict';
    var X = null, enc = new TextEncoder();
"""

LIBGME_TAIL = """    var imports = runtime(function () { return X.memory.buffer; }, { emscripten_notify_memory_growth: function () { } }, 'libgme');
    function start(instance) { X = instance.exports; if (X._initialize) X._initialize(); }
    function failed(e) { console.error('libgme: WebAssembly did not start (' + e + '). It needs a browser of 2023 or later.'); }
    function load(b64, size) {
        if (typeof WebAssembly === 'undefined') { failed('no WebAssembly'); return; }
        var code;
        try { code = inflate(bytes(b64), size); } catch (e) { failed(e); return; }
        try {
            var m = new WebAssembly.Module(code);
            start(new WebAssembly.Instance(m, imports(m)));
        } catch (e) {
            WebAssembly.compile(code).then(function (m) { return WebAssembly.instantiate(m, imports(m)).then(start); }).catch(failed);
        }
    }
    return { load: load, ready: function () { return X !== null; }, exports: function () { return X; } };
})();
"""


def shared():
    """The parts of bridge.js between // <shared> and // </shared>"""
    text = (ROOT / 'tools/web/bridge.js').read_text(encoding='utf-8')
    # each part starts after the rest of its marker line
    return ''.join(part.split('\n', 1)[1].split('// </shared>')[0] for part in text.split('// <shared>')[1:])


def make_libgme(wasm):
    data = pathlib.Path(wasm).read_bytes()
    names = {f for _, f in exports_of(data)}
    wanted = set(re.findall(r'\b(ctb_\w+)\(', (EXT / 'source/src/core/ct_gme.h').read_text(encoding='utf-8'))) | {'malloc', 'free', 'memory'}
    if wanted - names:
        sys.exit('this libgme module lacks: ' + ', '.join(sorted(wanted - names)))
    packer = zlib.compressobj(9, zlib.DEFLATED, -15)
    packed = packer.compress(data) + packer.flush()
    out = LIBGME_HEAD + '    ' + shared().strip() + '\n' + LIBGME_TAIL
    out += "\nGMChiptune_libgme.load('" + base64.b64encode(packed).decode() + f"', {len(data)});\n"
    (EXT / 'GMChiptune_libgme.js').write_text(out, encoding='utf-8', newline='\n')
    print(f'GMChiptune_libgme.js: {len(out) / 1024:.0f} KB, {len(gzip.compress(out.encode(), 9)) / 1024:.0f} KB gzipped '
          f'(wasm alone {len(data) / 1024:.0f} KB)')


def exports_of(data):
    """The names that a module exports"""
    def number(at):
        value = shift = 0
        while True:
            b = data[at]
            value |= (b & 127) << shift
            at, shift = at + 1, shift + 7
            if b < 128:
                return value, at
    at = 8
    while at < len(data):
        kind, at = data[at], at + 1
        size, at = number(at)
        if kind == 7:
            count, i = number(at)
            for _ in range(count):
                n, i = number(i)
                field = data[i:i + n].decode()
                i += n
                k = data[i]
                _, i = number(i + 1)
                yield k, field
            return
        at += size


if __name__ == '__main__':
    if sys.argv[1:] == ['--yy']:
        yy()
    elif sys.argv[1:2] == ['--libgme']:
        make_libgme(sys.argv[2])
    else:
        make(sys.argv[1])
