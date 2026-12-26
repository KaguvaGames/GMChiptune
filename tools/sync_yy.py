"""Puts back into GMChiptune.yy what extgen's output lacks (run by tools/mac/extgen.sh; twice does no harm):
- the HTML5 file GMChiptune.js (tools/web/make_web.py --yy),
- libgme's own library files next to ours (kind 1 = copied with the game): libgme.dll (Windows), libgme.dylib (macOS),
  libgme.so (Linux), and GMChiptune_libgme.js (HTML5: libgme's own WebAssembly module).
- libgme.xcframework (iOS: a dynamic framework, "embed": 1 = Xcode copies it into the app), from iOSSourceFromMac/libgme.zip.
  Android's libgme.so files are in AndroidSource/libs/<abi>/ and are packed by GameMaker's Gradle build like ours."""
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
YY = ROOT / 'source/GMChiptune_gml/extensions/GMChiptune/GMChiptune.yy'
# copyToTargets: Windows 64, macOS 2, Linux 128, HTML5 32
LIBS = [('libgme.dll', 64), ('libgme.dylib', 2), ('libgme.so', 128), ('GMChiptune_libgme.js', 32)]

ENTRY = '''    {
      "$GMExtensionFile": "v1",
      "%Name": "",
      "constants": [],
      "copyToTargets": {targets},
      "filename": "{name}",
      "final": "",
      "functions": [],
      "init": "",
      "kind": {kind},
      "name": "",
      "origname": "",
      "ProxyFiles": [],
      "resourceType": "GMExtensionFile",
      "resourceVersion": "2.0",
      "uncompress": false,
      "usesRunnerInterface": false
    },
'''


def add_libs():
    text = YY.read_text(encoding='utf-8')
    at = text.index('"files": [') + len('"files": [')
    at = text.index('\n', at) + 1
    added = []
    for name, targets in reversed(LIBS):
        if f'"filename": "{name}"' in text or not (YY.parent / name).exists():
            continue
        kind = 5 if name.endswith('.js') else 1  # 5 = JavaScript: the runner loads it with the game
        text = text[:at] + ENTRY.replace('{targets}', str(targets)).replace('{name}', name).replace('{kind}', str(kind)) + text[at:]
        added.append(name)
    if added:
        YY.write_text(text, encoding='utf-8', newline='\n')
        print('added to GMChiptune.yy:', ', '.join(reversed(added)))


def add_ios():
    text = YY.read_text(encoding='utf-8')
    if '"libgme.xcframework"' in text or not (YY.parent / 'iOSSourceFromMac/libgme.zip').exists():
        return
    key = '"iosThirdPartyFrameworkEntries": ['
    at = text.index(key) + len(key)
    entry = """
    {
      "$GMExtensionFrameworkEntry": "",
      "%Name": "libgme.xcframework",
      "embed": 1,
      "name": "libgme.xcframework",
      "resourceType": "GMExtensionFrameworkEntry",
      "resourceVersion": "2.0",
      "weakReference": false
    },"""
    # after GMChiptune.xcframework's entry
    end = text.index('}', text.index('"GMChiptune.xcframework"', at)) + 1
    more = text[end:].lstrip().startswith(',')
    if more:
        end = text.index(',', end) + 1
    text = text[:end] + ('' if more else ',') + entry.rstrip(',') + (',' if more else '') + text[end:]
    YY.write_text(text, encoding='utf-8', newline='\n')
    print('added to GMChiptune.yy: libgme.xcframework (embed 1)')


subprocess.check_call([sys.executable, str(ROOT / 'tools/web/make_web.py'), '--yy'])
add_libs()
add_ios()
