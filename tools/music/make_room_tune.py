"""Writes the demo's own tunes, each for several sound chips, with every voice of each chip at work: "Four Chips" for the page "One tune, four
chips", "Night Lights" for the concert and the waves, "Little Hero" for the run.

    python tools/music/make_room_tune.py        writes source/GMChiptune_gml/datafiles/chiptune_room/*

The tunes are Kaguva's own (CC0, see LICENSE-THIRD-PARTY.txt). The players of the files come from make_chips.py.
"""
import math, struct
import make_chips as mc
from make_chips import Stream, hz

OUT = mc.ROOT / 'source/GMChiptune_gml/datafiles/chiptune_room'
STEP = 0.1                          # seconds of a sixteenth note: 150 beats a minute

# eight bars of sixteen sixteenths
LEAD = [(76, 3), (74, 1), (72, 2), (69, 2), (76, 2), (79, 2), (81, 4),      (81, 3), (79, 1), (77, 2), (76, 2), (77, 4), (72, 4),
        (79, 3), (77, 1), (76, 2), (72, 2), (76, 2), (79, 2), (84, 4),      (83, 3), (81, 1), (79, 2), (74, 2), (79, 4), (83, 4),
        (84, 2), (83, 2), (81, 2), (76, 2), (81, 2), (84, 2), (88, 4),      (86, 2), (84, 2), (81, 2), (77, 2), (84, 4), (81, 4),
        (77, 2), (81, 2), (86, 2), (84, 2), (83, 2), (79, 2), (86, 4),      (88, 3), (86, 1), (83, 2), (80, 2), (76, 2), (80, 2), (83, 4)]
CHORDS = [(45, (57, 60, 64))] * 2 + [(41, (57, 60, 65))] * 2 + [(48, (55, 60, 64))] * 2 + [(43, (55, 59, 62))] * 2 + \
         [(45, (57, 60, 64))] * 2 + [(41, (57, 60, 65))] * 2 + [(38, (57, 62, 65)), (43, (55, 59, 62))] + [(40, (56, 59, 64))] * 2     # half bars
KICK, SNARE, HAT = 1, 2, 3
BEAT = [KICK, 0, HAT, 0, SNARE, 0, HAT, HAT, KICK, 0, KICK, HAT, SNARE, 0, HAT, 0]
FILL = [KICK, 0, HAT, 0, SNARE, 0, HAT, 0, KICK, 0, SNARE, 0, SNARE, SNARE, SNARE, SNARE]
assert sum(n for _, n in LEAD) == 128 and len(CHORDS) == 16
BASS = {0: (0, 2), 2: (0, 1), 3: (12, 2), 5: (0, 1), 6: (12, 2)}    # in each half bar: when -> (how much higher, how long)
ARP = (0, 1, 2, 3, 2, 1, 2, 3)
TITLE = 'Four Chips'

AM, F, C, G, DM, E = (45, (57, 60, 64)), (41, (57, 60, 65)), (48, (55, 60, 64)), (43, (55, 59, 62)), (38, (57, 62, 65)), (40, (56, 59, 64))
NIGHT = dict(TITLE='Night Lights', STEP=0.11,
             LEAD=[(69, 3), (72, 3), (76, 6), (74, 2), (72, 2),          (72, 3), (69, 3), (77, 6), (76, 2), (74, 2),
                   (76, 3), (79, 3), (84, 6), (83, 2), (79, 2),          (79, 3), (74, 3), (83, 6), (81, 2), (79, 2),
                   (81, 3), (77, 3), (74, 6), (81, 2), (77, 2),          (76, 3), (81, 3), (84, 6), (83, 2), (81, 2),
                   (84, 3), (81, 3), (77, 4), (81, 2), (84, 2), (86, 2), (88, 6), (86, 2), (83, 4), (80, 4)],
             CHORDS=[AM, AM, F, F, C, C, G, G, DM, DM, AM, AM, F, F, E, E],
             BASS={0: (0, 1), 1: (0, 1), 2: (12, 1), 3: (0, 1), 4: (0, 1), 5: (0, 1), 6: (12, 1), 7: (0, 1)}, ARP=(0, 2, 1, 3, 2, 1, 3, 2),
             BEAT=[KICK, 0, HAT, HAT, SNARE, 0, HAT, 0, KICK, HAT, KICK, 0, SNARE, 0, HAT, HAT],
             FILL=[KICK, 0, HAT, HAT, SNARE, 0, HAT, 0, KICK, 0, KICK, SNARE, SNARE, HAT, SNARE, SNARE])
HERO = dict(TITLE='Little Hero', STEP=0.1,
            LEAD=[(79, 2), (76, 1), (79, 1), (84, 4), (83, 2), (84, 2), (86, 4),    (83, 2), (79, 1), (83, 1), (86, 4), (84, 2), (83, 2), (79, 4),
                  (81, 2), (84, 1), (81, 1), (88, 4), (86, 2), (84, 2), (81, 4),    (84, 2), (81, 2), (77, 2), (81, 2), (84, 6), (86, 2),
                  (88, 3), (86, 1), (84, 2), (79, 2), (84, 4), (88, 4),             (86, 3), (84, 1), (83, 2), (79, 2), (86, 4), (83, 4),
                  (81, 2), (84, 2), (89, 4), (88, 2), (86, 2), (83, 2), (86, 2),    (84, 3), (79, 1), (76, 2), (79, 2), (84, 6), (79, 2)],
            CHORDS=[C, C, G, G, AM, AM, F, F, C, C, G, G, F, G, C, C],
            BASS={0: (0, 2), 3: (0, 1), 4: (7, 2), 6: (12, 1)}, ARP=(0, 1, 2, 1, 3, 2, 1, 2),
            BEAT=[KICK, 0, HAT, KICK, SNARE, 0, HAT, 0, KICK, 0, HAT, 0, SNARE, 0, HAT, HAT],
            FILL=[KICK, 0, HAT, KICK, SNARE, 0, HAT, 0, SNARE, 0, SNARE, HAT, SNARE, SNARE, SNARE, SNARE])


def tune(song):
    assert sum(n for _, n in song['LEAD']) == 128 and len(song['CHORDS']) == 16
    globals().update(song)


def steps():
    """For each sixteenth: what starts in it"""
    out = [dict() for _ in range(128)]
    at = 0
    for note, n in LEAD:
        out[at]['lead'] = (note, n)
        out[(at + 3) % 128]['echo'] = (note, min(n, 3))
        at += n
    for i in range(128):
        root, chord = CHORDS[i // 8]
        up = list(chord) + [chord[0] + 12]
        out[i]['arp'] = (up[ARP[i % 8]] + 12, 1)
        if i % 8 in BASS:
            out[i]['bass'] = (root + BASS[i % 8][0], BASS[i % 8][1])
        if i % 8 in (0, 3, 6):
            for k in range(3):
                out[i][f'pad{k}'] = (chord[k], 2)
        d = (FILL if i // 16 in (3, 7) else BEAT)[i % 16]
        if d:
            out[i]['drum'] = (d, 1)
    return out


def frames(rate):
    """For each frame: {part: (note, frames since it began, frames it lasts)}"""
    out, count = [], round(128 * STEP * rate)
    st, now = steps(), {}
    begun = -1
    for f in range(count):
        i = int(f / (STEP * rate) + 1e-6)
        for p in now:
            now[p] = (now[p][0], now[p][1] + 1, now[p][2])
        if i != begun:
            begun = i
            for p, (note, n) in st[i % 128].items():
                now[p] = (note, 0, round(n * STEP * rate))
        out.append({p: v for p, v in now.items() if p == 'drum' or v[1] < v[2]})
    return out


def stream(chip, rate):
    s = Stream()
    chip.init(s)
    s.end_frame()
    for fr in frames(rate):
        chip.frame(s, fr)
        s.end_frame()
    return s.encode(1)


class Nes(mc.Nes):
    """Pulse 1 = lead, pulse 2 = arpeggio, triangle = bass, noise = drums, and the samples' converter thumps with the kick"""

    def pulse(self, s, at, v, duty, start, floor, every):
        if v is None:
            s.w(at, duty | 0x30)
            return
        note, age, _ = v
        p = round(self.clock / (16 * hz(note) * (1 + (0.004 * math.sin(age * 0.75) if age > 9 else 0)))) - 1
        s.w(at, duty | 0x30 | mc.envelope(age, start, floor, every))
        s.w(at + 2, p & 0xFF)
        if age == 0 or s.shadow.get(at + 3) != (p >> 8) | 8:
            s.w(at + 3, (p >> 8) | 8, age == 0)

    def frame(self, s, ch):
        self.pulse(s, 0, ch.get('lead'), 0x80, 13, 7, 4)
        self.pulse(s, 4, ch.get('arp'), 0x40, 6, 3, 2)
        v = ch.get('bass')
        if v is None:
            s.w(8, 0x80)
            if s.shadow.get('b'):
                s.w(0x0B, s.shadow.get(0x0B, 8), True)
            s.shadow['b'] = False
        else:
            p = round(self.clock / (32 * hz(v[0]))) - 1
            s.w(8, 0xFF)
            s.w(0x0A, p & 0xFF)
            s.w(0x0B, (p >> 8) | 8, v[1] == 0)
            s.shadow['b'] = True
        d, age, _ = ch.get('drum', (0, 99, 0))
        loud = {0: 0, KICK: 12 - age * 4, SNARE: 13 - age, HAT: 7 - age * 2}[d]
        s.w(0x0C, 0x30 | max(0, loud))
        if d and age == 0:
            s.w(0x0E, {KICK: 0x0D, SNARE: 0x05, HAT: 0x01}[d])
            s.w(0x0F, 8, True)
        if d == KICK and age < 6:
            s.w(0x11, (100, 10, 84, 24, 64, 40)[age])


class Gb(mc.Gb):
    """Square 1 = lead, square 2 = arpeggio, wave = bass, noise = drums"""

    def init(self, s):
        super().init(s)
        s.w(0x16, 0x40, True)

    def frame(self, s, ch):
        for part, at, env in (('lead', 0x12, 0xC4), ('arp', 0x17, 0x62)):
            v = ch.get(part)
            if v and v[1] == 0:
                x = 2048 - round(131072 / hz(v[0]))
                s.w(at, env, True)
                s.w(at + 1, x & 0xFF, True)
                s.w(at + 2, 0x80 | (x >> 8), True)
        v = ch.get('bass')
        if v and v[1] == 0:
            x = 2048 - round(65536 / hz(v[0]))
            s.w(0x1C, 0x20, True)
            s.w(0x1D, x & 0xFF, True)
            s.w(0x1E, 0x80 | (x >> 8), True)
        elif v is None:
            s.w(0x1C, 0x00)
        d, age, _ = ch.get('drum', (0, 99, 0))
        if d and age == 0:
            s.w(0x21, {KICK: 0xC1, SNARE: 0xC2, HAT: 0x51}[d], True)
            s.w(0x22, {KICK: 0x73, SNARE: 0x41, HAT: 0x10}[d], True)
            s.w(0x23, 0x80, True)


def make_nsf():
    init, play = mc.player_6502(0x4000, 0x00, 1)
    code, lab = mc.assemble(0x8000, init + [0x60] + play + mc.tables([stream(Nes(), 60.0988)]))
    head = b'NESM\x1a' + bytes([1, 1, 1]) + struct.pack('<HHH', 0x8000, lab['init'], lab['play'])
    head += mc.text(TITLE, 32) + mc.text(mc.AUTHOR, 32) + mc.text(mc.COPYRIGHT, 32)
    head += struct.pack('<H', 16639) + bytes(8) + struct.pack('<H', 19997) + bytes([0, 0]) + bytes(4)
    assert len(head) == 128 and len(code) < 0x7F00
    return head + code


def make_gbs():
    init, play = mc.player_gb(0xC000, 1)
    code, lab = mc.assemble(0x0470, init + play + mc.tables([stream(Gb(), 59.7275)]))
    head = b'GBS' + bytes([1, 1, 1]) + struct.pack('<HHHH', 0x0470, lab['init'], lab['play'], 0xFFFE)
    head += bytes([0, 0]) + mc.text(TITLE, 32) + mc.text(mc.AUTHOR, 32) + mc.text(mc.COPYRIGHT, 32)
    assert len(code) < 0x7B00, len(code)
    return head + code


# voice -> (feedback and algorithm, for each operator: multiple, level, first decay, second decay, sustain and release)
FM = {'lead': (0x2C, (1, 0x1E, 5, 2, 0x26), (1, 0x10, 6, 3, 0x27), (2, 0x2A, 8, 2, 0x36), (1, 0x16, 6, 3, 0x27)),
      'bass': (0x34, (1, 0x16, 9, 2, 0x35), (1, 0x0A, 5, 3, 0x28), (0, 0x24, 8, 2, 0x35), (1, 0x12, 5, 3, 0x28)),
      'pad': (0x24, (2, 0x26, 10, 4, 0x46), (1, 0x1E, 10, 5, 0x47), (3, 0x2E, 12, 4, 0x46), (1, 0x22, 10, 5, 0x47)),
      'kick': (0x04, (1, 0x30, 18, 10, 0xF9), (1, 0x04, 14, 10, 0xF9), (1, 0x7F, 18, 10, 0xF9), (1, 0x08, 14, 10, 0xF9))}


def sega_log(tune, fm, rate=60):
    """FM 1 = lead, 2 = bass, 3 to 5 = chords, 6 = kick; the three squares of the PSG = arpeggio, echo and arpeggio, its noise = snare, hats"""
    def key(v):
        return v if v < 3 else v + 1

    def pitch(v, f):
        block, num = mc.ym2612_fnum(f)
        return [('fm', v // 3, 0xA4 + v % 3, block << 3 | num >> 8), ('fm', v // 3, 0xA0 + v % 3, num & 0xFF)]
    init = [('fm', 0, 0x22, 0), ('fm', 0, 0x27, 0), ('fm', 0, 0x2B, 0)]
    parts = ['lead', 'bass', 'pad0', 'pad1', 'pad2', 'kick']
    for v, p in enumerate(parts):
        patch = FM[p.rstrip('012')]
        for slot, (mul, tl, d1, d2, sr) in zip((0, 8, 4, 12), patch[1:]):
            for reg, value in ((0x30, mul), (0x40, tl), (0x50, 0x1F), (0x60, d1), (0x70, d2), (0x80, sr)):
                init.append(('fm', v // 3, reg + slot + v % 3, value))
        init += [('fm', v // 3, 0xB0 + v % 3, patch[0]), ('fm', v // 3, 0xB4 + v % 3, (0xC0, 0xC0, 0x80, 0xC0, 0x40, 0xC0)[v])]
    init += [('psg', 0x9F), ('psg', 0xBF), ('psg', 0xDF), ('psg', 0xFF), ('psg', 0xE4)]
    out, down = [init], {}
    for ch in frames(rate):
        w = []
        d, dage, _ = ch.get('drum', (0, 99, 0))
        for v, p in enumerate(parts):
            n = (0, dage, 0) if p == 'kick' and d == KICK and dage < 9 else (None if p == 'kick' else ch.get(p))
            if n is None:
                if down.get(v):
                    w.append(('fm', 0, 0x28, key(v)))
                down[v] = False
                continue
            f = 44 + 150 * 0.62 ** n[1] if p == 'kick' else hz(n[0]) * (1 + (0.005 * math.sin(n[1] * 0.7) if p == 'lead' and n[1] > 10 else 0))
            if n[1] == 0:
                w += [('fm', 0, 0x28, key(v))] + pitch(v, f) + [('fm', 0, 0x28, 0xF0 | key(v))]
                down[v] = True
            elif p == 'kick' or p == 'lead' and n[1] > 10:
                w += pitch(v, f)
        for t, (p, first, up) in enumerate((('arp', 7, 0), ('echo', 8, 0), ('arp', 11, 12))):
            n = ch.get(p)
            if n is None:
                w.append(('psg', 0x9F | t << 5))
                continue
            if n[1] == 0:
                x = min(1023, round(3579545 / (32 * hz(n[0] + up))))
                w += [('psg', 0x80 | t << 5 | (x & 15)), ('psg', x >> 4)]
            w.append(('psg', 0x90 | t << 5 | min(15, first + n[1] // 2)))
        if d in (SNARE, HAT):
            if dage == 0:
                w.append(('psg', 0xE5 if d == SNARE else 0xE4))
            w.append(('psg', 0xF0 | min(15, (2 + dage) if d == SNARE else (6 + dage * 2))))
        elif dage == 0:
            w.append(('psg', 0xFF))
        out.append(w)
    return out


def make_spc():
    s, kof = Stream(), [0]
    s.end_frame()
    voices = ['lead', 'bass', 'arp', 'echo', 'pad0', 'pad2', 'kick', 'noise']
    for ch in frames(8000 / 133):
        d, dage, _ = ch.get('drum', (0, 99, 0))
        on = off = 0
        for v, p in enumerate(voices):
            n = ch.get(p)
            if p == 'kick':
                n = (0, dage, 0) if d == KICK and dage < 9 else None
            if p == 'noise':
                n = (0, dage, 0) if d in (SNARE, HAT) and dage < (9 if d == SNARE else 3) else None
            if n is None:
                off |= 1 << v
                continue
            f = 40 + 150 * 0.65 ** n[1] if p == 'kick' else hz(n[0]) * (1 + (0.005 * math.sin(n[1] * 0.7) if p == 'lead' and n[1] > 10 else 0))
            if p == 'noise':
                if n[1] == 0:
                    s.w(0x10 * v, 0x40 if d == SNARE else 0x20)
                    s.w(0x10 * v + 1, 0x40 if d == SNARE else 0x20)
                    s.w(0x6C, 0x20 | (0x1B if d == SNARE else 0x1F))
            else:
                x = round(f * 4096 * 32 / 32000)
                s.w(0x10 * v + 2, x & 0xFF)
                s.w(0x10 * v + 3, x >> 8)
            if n[1] == 0:
                on |= 1 << v
        s.w(0x5C, off)
        if on:
            s.w(0x4C, on, True)
        s.end_frame()
    data, loop = s.encode(1)
    spc = bytearray(mc.make_spc())              # its header and player; the music, the samples and the voices are replaced
    ram, dsp = memoryview(spc)[0x100:0x10100], memoryview(spc)[0x10100:0x10180]
    place = bytes(ram[0x0200:0x0300])
    # the player ends with BRA frame after "again": the stream begins right after it
    from_code = find_stream(place)
    base = 0x0200 + from_code
    assert base + len(data) < 0xEF00, len(data)
    ram[0x0200:0xF100] = bytes(0xEF00)
    code = bytearray(place[:from_code])
    # the two bytes of the loop point: 8F lo 00 8F hi 01, the last such pair
    k = bytes(code).rindex(bytes([0x01, 0x2F]))
    again = base + loop
    code[k - 1] = again >> 8
    code[k - 4] = again & 0xFF
    ram[0x0200:0x0200 + len(code)] = bytes(code)
    ram[base:base + len(data)] = data

    def brr(fn):
        x = [max(-8, min(7, round(fn(i / 32)))) & 15 for i in range(32)]
        b = [x[i] << 4 | x[i + 1] for i in range(0, 32, 2)]
        return bytes([0xB0] + b[:8] + [0xB3] + b[8:])
    waves = [lambda t: 6 if t < 0.25 else -4, lambda t: 7 * math.sin(6.2832 * t) + 1.5 * math.sin(12.5664 * t),
             lambda t: 7 - 14 * t, lambda t: 7 * math.sin(6.2832 * t)]
    for i, fn in enumerate(waves):
        a = 0xF000 + 0x20 * i + 0x20
        ram[0xF000 + 4 * i:0xF004 + 4 * i] = struct.pack('<HH', a, a)
        ram[a:a + 18] = brr(fn)
    #          left, right, sample, attack and decay, sustain
    table = [(0x38, 0x38, 0, 0xDF, 0x70), (0x58, 0x58, 1, 0xDF, 0x8E), (0x12, 0x26, 2, 0xAF, 0x34), (0x1C, 0x0C, 0, 0xCF, 0x73),
             (0x24, 0x12, 2, 0xAD, 0x72), (0x12, 0x24, 2, 0xAD, 0x72), (0x7F, 0x7F, 3, 0xFF, 0xF2), (0x40, 0x40, 0, 0xBF, 0x18)]
    for v, (l, r, sample, a1, a2) in enumerate(table):
        dsp[0x10 * v:0x10 * v + 8] = bytes([l, r, 0, 0, sample, a1, a2, 0])
    dsp[0x3D] = 0x80            # the last voice is noise
    dsp[0x5D] = 0xF0
    dsp[0x6C] = 0x3C
    spc[0x2E:0x4E] = mc.text(TITLE, 32)
    spc[0x4E:0x6E] = mc.text('GMChiptune demo', 32)
    return bytes(spc)


def find_stream(code):
    """Where the player's code ends: MOV $00,#lo; MOV $01,#hi; BRA frame"""
    for i in range(len(code) - 8):
        if code[i] == 0x8F and code[i + 2] == 0x00 and code[i + 3] == 0x8F and code[i + 5] == 0x01 and code[i + 6] == 0x2F:
            return i + 8
    raise ValueError('player')


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    mc.sega_log = sega_log
    mc.GAME = 'GMChiptune demo'
    def write(name, data):
        (OUT / name).write_bytes(data)
        print(f'{name:10} {len(data):7} bytes')
    write('room.nsf', make_nsf())
    write('room.gbs', make_gbs())
    write('room.vgm', mc.make_vgm('ym2612', TITLE))
    write('room.spc', make_spc())
    tune(NIGHT)
    write('night.vgm', mc.make_vgm('ym2612', TITLE))
    write('night.spc', make_spc())
    write('night.gbs', make_gbs())
    tune(HERO)
    write('hero.nsf', make_nsf())


if __name__ == '__main__':
    main()
