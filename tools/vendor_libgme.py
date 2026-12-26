"""Copies libgme (game_music_emu) from its official source archive into the extension, unchanged.

    python tools/vendor_libgme.py <libgme-0.6.6-src.tar.gz>

Get the archive from https://github.com/libgme/game-music-emu/releases. The script checks its SHA-256 (below), then copies the
library's sources, its CMake files and licence to source/GMChiptune_gml/extensions/GMChiptune/source/third_party/libgme.
Left out: demo/, player/, test/ (not built), and the MAME YM2612 emulator (Ym2612_MAME.*, GPL-2.0: GMChiptune builds the
LGPL Nuked one) with its licence.gpl2.txt. Nothing else is changed: LGPL-2.1 lets anyone build the same library from this copy.
"""
import hashlib, pathlib, shutil, sys, tarfile

VERSION = '0.6.6'
SHA256 = 'e24407e28b0f9cff49fe725c9b5f71c0d6afd85176e907a3413188dc8dc142b7'
ROOT = pathlib.Path(__file__).resolve().parents[1]
DEST = ROOT / 'source/GMChiptune_gml/extensions/GMChiptune/source/third_party/libgme'
KEEP = ('gme/', 'cmake/', 'CMakeLists.txt', 'license.txt', 'readme.txt', 'changes.txt', 'gme.txt', 'design.txt')
DROP = ('gme/Ym2612_MAME.cpp', 'gme/Ym2612_MAME.h')


def main(archive):
    data = pathlib.Path(archive).read_bytes()
    if hashlib.sha256(data).hexdigest() != SHA256:
        sys.exit(f'{archive}: not the official libgme {VERSION} archive (SHA-256 differs)')
    if DEST.exists():
        shutil.rmtree(DEST)
    with tarfile.open(archive) as t:
        for m in t.getmembers():
            name = m.name.split('/', 1)[1] if '/' in m.name else ''
            if not m.isfile() or not name.startswith(KEEP) or name in DROP:
                continue
            out = DEST / name
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_bytes(t.extractfile(m).read())
    (DEST / 'VERSION.txt').write_text(f'libgme {VERSION}, from libgme-{VERSION}-src.tar.gz (SHA-256 {SHA256}).\n'
                                      'Unchanged, without demo/, player/, test/ and the GPL MAME YM2612 emulator.\n', encoding='utf-8')
    print('copied to', DEST.relative_to(ROOT), sum(1 for _ in DEST.rglob('*') if _.is_file()), 'files')


if __name__ == '__main__':
    main(sys.argv[1])
