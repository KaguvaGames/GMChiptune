"""Writes GMChiptune's test and demo music: one file for each format libgme plays, byte by byte.

    python tools/music/make_chips.py            writes source/GMChiptune_gml/datafiles/chiptune_test/*

Everything here is made by this script: the tunes are Kaguva Games' own (CC0, see LICENSE-THIRD-PARTY.txt), and so are the
small players in each file (6502, HuC6280, Z80, Game Boy and SPC700 machine code, assembled below). No game music is used.

Each player reads a "register stream": per frame, pairs of (register, value) ended by 0xFF; 0xFE jumps to the loop point.
The music (notes, envelopes) is worked out here in Python, so every player is only some 40 bytes.
"""
import gzip, math, pathlib, struct, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / 'source/GMChiptune_gml/datafiles/chiptune_test'

# ---------------------------------------------------------------------------------------------------------------------
# The tunes, in eighth notes at 120 beats a minute (an eighth = 0.25 s)
# ---------------------------------------------------------------------------------------------------------------------

THEME_LEAD = [(76, 2), (79, 2), (84, 2), (79, 2), (76, 1), (74, 1), (72, 2), (74, 4),
              (76, 2), (77, 2), (79, 4), (81, 2), (79, 2), (77, 2), (76, 2),
              (74, 2), (76, 2), (77, 2), (79, 2), (81, 2), (83, 2), (84, 4),
              (83, 2), (81, 2), (79, 2), (77, 2), (76, 4), (72, 4)]
THEME_BASS = []
for root in [48, 55, 53, 48, 50, 55, 53, 48]:
    THEME_BASS += [(root, 2), (root + 7, 2), (root, 2), (root + 7, 2)]
THEME_HAT = [(1, 1)] * 64          # 1 = a hit on every eighth; the first of each beat louder
JINGLE_LEAD = [(72, 1), (76, 1), (79, 1), (84, 3), (None, 2)]
JINGLE_BASS = [(48, 4), (None, 4)]
JINGLE_HAT = [(1, 1), (None, 1), (1, 1), (None, 5)]
EIGHTH = 0.25

TUNES = [
    {'name': 'Kaguva Theme', 'lead': THEME_LEAD, 'bass': THEME_BASS, 'hat': THEME_HAT, 'loop': True},
    {'name': 'Short Jingle', 'lead': JINGLE_LEAD, 'bass': JINGLE_BASS, 'hat': JINGLE_HAT, 'loop': False},
]
AUTHOR = 'Kaguva Games'
GAME = 'GMChiptune tests'
COPYRIGHT = '2026 Kaguva Games, CC0'

for t in TUNES:
    for part in ('lead', 'bass', 'hat'):
        assert sum(n for _, n in t[part]) == sum(n for _, n in t['lead']), (t['name'], part)


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def frames(tune, rate):
    """For each frame: {channel: (note or None, frame in the note, index)}; how many frames the tune has"""
    total = sum(n for _, n in tune['lead'])
    count = round(total * EIGHTH * rate)
    out = [dict() for _ in range(count)]
    for part in ('lead', 'bass', 'hat'):
        at = 0
        for index, (note, n) in enumerate(tune[part]):
            first, last = round(at * EIGHTH * rate), round((at + n) * EIGHTH * rate)
            for f in range(first, min(last, count)):
                out[f][part] = (note, f - first, index)
            at += n
    return out, count


# ---------------------------------------------------------------------------------------------------------------------
# Register streams
# ---------------------------------------------------------------------------------------------------------------------

class Stream:
    """Writes per frame, only where a register changes (or must be written again)"""

    def __init__(self):
        self.frames = []
        self.shadow = {}
        self.now = []

    def w(self, reg, value, force=False):
        value &= 0xFF
        if force or self.shadow.get(reg) != value:
            self.now.append((reg, value))
            self.shadow[reg] = value

    def end_frame(self):
        self.frames.append(self.now)
        self.now = []

    def encode(self, loop_frame):
        """bytes, offset of the loop point. The stream ends with 0xFE (go to the loop point)"""
        b, loop = bytearray(), 0
        for i, fr in enumerate(self.frames):
            if i == loop_frame:
                loop = len(b)
            for reg, value in fr:
                assert reg < 0xFE, reg
                b += bytes([reg, value])
            b.append(0xFF)
        if loop_frame >= len(self.frames):
            loop = len(b)
            b.append(0xFF)
        b.append(0xFE)
        return bytes(b), loop


def envelope(age, start, floor, every):
    return max(floor, start - age // every)


def song_stream(chip, tune, rate):
    """Initial writes (frame 0), then the tune. Returns (bytes, loop offset)"""
    s = Stream()
    chip.init(s)
    s.end_frame()
    fr, count = frames(tune, rate)
    for f in range(count):
        chip.frame(s, fr[f])
        s.end_frame()
    if tune['loop']:
        return s.encode(1)
    chip.silence(s)
    s.end_frame()
    return s.encode(len(s.frames))


# ---------------------------------------------------------------------------------------------------------------------
# Chips: how a note becomes register writes
# ---------------------------------------------------------------------------------------------------------------------

class Nes:
    """2A03: pulse 1 = lead, triangle = bass, noise = hat. Registers $4000 + reg"""
    clock = 1789773

    def init(self, s):
        s.w(0x15, 0x0F, True)
        s.w(0x01, 0x08, True)   # no sweeps
        s.w(0x05, 0x08, True)
        s.w(0x00, 0x30)
        s.w(0x08, 0x80)
        s.w(0x0C, 0x30)

    def frame(self, s, ch):
        note, age, i = ch.get('lead', (None, 0, 0))
        if note is None:
            s.w(0x00, 0xB0)
        else:
            p = round(self.clock / (16 * hz(note))) - 1
            s.w(0x00, 0xB0 | envelope(age, 12, 5, 3))
            s.w(0x02, p & 0xFF)
            if age == 0 or s.shadow.get(0x03) != (p >> 8) | 0x08:
                s.w(0x03, (p >> 8) | 0x08, age == 0)
        note, age, i = ch.get('bass', (None, 0, 0))
        if note is None or age >= 13:
            s.w(0x08, 0x80)
            if (note is None and age == 0) or age == 13:
                s.w(0x0B, s.shadow.get(0x0B, 0) or 0x08, True)
        else:
            p = round(self.clock / (32 * hz(note))) - 1
            s.w(0x08, 0xFF)
            s.w(0x0A, p & 0xFF)
            s.w(0x0B, (p >> 8) | 0x08, age == 0)
        note, age, i = ch.get('hat', (None, 0, 0))
        if note is None or age > 6:
            s.w(0x0C, 0x30)
        else:
            loud = 10 if i % 2 == 0 else 6
            s.w(0x0C, 0x30 | max(0, loud - age * 2))
            s.w(0x0E, 0x03 if i % 2 == 0 else 0x01)
            if age == 0:
                s.w(0x0F, 0x08, True)

    def silence(self, s):
        s.w(0x00, 0x30)
        s.w(0x08, 0x80)
        s.w(0x0B, 0x08, True)
        s.w(0x0C, 0x30)


class Gb:
    """Game Boy: square 1 = lead, wave = bass, noise = hat. Registers $FF00 + reg"""
    WAVE = [0x01, 0x23, 0x45, 0x67, 0x89, 0xAB, 0xCD, 0xEF, 0xFE, 0xDC, 0xBA, 0x98, 0x76, 0x54, 0x32, 0x10]

    def init(self, s):
        s.w(0x26, 0x80, True)
        s.w(0x24, 0x77, True)
        s.w(0x25, 0xFF, True)
        s.w(0x10, 0x00, True)
        s.w(0x11, 0x80, True)
        s.w(0x1A, 0x00, True)
        for k, v in enumerate(self.WAVE):
            s.w(0x30 + k, v, True)
        s.w(0x1A, 0x80, True)
        s.w(0x1C, 0x20, True)
        s.w(0x22, 0x00, True)

    def frame(self, s, ch):
        note, age, i = ch.get('lead', (None, 0, 0))
        if note is not None and age == 0:
            x = 2048 - round(131072 / hz(note))
            s.w(0x12, 0xC3, True)
            s.w(0x13, x & 0xFF, True)
            s.w(0x14, 0x80 | (x >> 8), True)
        elif note is None and age == 0:
            s.w(0x12, 0x00, True)
        note, age, i = ch.get('bass', (None, 0, 0))
        if note is not None and age == 0:
            x = 2048 - round(65536 / hz(note))
            s.w(0x1C, 0x20, True)
            s.w(0x1D, x & 0xFF, True)
            s.w(0x1E, 0x80 | (x >> 8), True)
        elif (note is None and age == 0) or age == 13:
            s.w(0x1C, 0x00, True)
        note, age, i = ch.get('hat', (None, 0, 0))
        if note is not None and age == 0:
            s.w(0x21, 0xA1 if i % 2 == 0 else 0x61, True)
            s.w(0x22, 0x10 if i % 2 == 0 else 0x00, True)
            s.w(0x23, 0x80, True)

    def silence(self, s):
        s.w(0x12, 0x00, True)
        s.w(0x1C, 0x00, True)
        s.w(0x21, 0x00, True)


class Psg:
    """AY-3-8910 / YM2149 (MSX, ZX Spectrum): A = lead, B = bass, C = hat (noise). Registers 0-13"""

    def __init__(self, clock):
        self.clock = clock

    def init(self, s):
        s.w(7, 0x1C, True)       # tones A and B, noise on C
        s.w(6, 0x02, True)
        for r in (8, 9, 10):
            s.w(r, 0, True)

    def frame(self, s, ch):
        for part, reg, vol in (('lead', 0, 0), ('bass', 2, 1)):
            note, age, i = ch.get(part, (None, 0, 0))
            if note is None:
                s.w(8 + vol, 0)
                continue
            p = round(self.clock / (16 * hz(note)))
            s.w(reg, p & 0xFF)
            s.w(reg + 1, p >> 8)
            s.w(8 + vol, envelope(age, 13, 8, 4) if part == 'lead' else (12 if age < 13 else 0))
        note, age, i = ch.get('hat', (None, 0, 0))
        if note is None or age > 5:
            s.w(10, 0)
        else:
            s.w(6, 0x02 if i % 2 == 0 else 0x01)
            s.w(10, max(0, (12 if i % 2 == 0 else 9) - age * 2))

    def silence(self, s):
        for r in (8, 9, 10):
            s.w(r, 0)


class Pokey:
    """Atari POKEY (SAP): 1 = lead, 2 = bass, 3 = hat. Registers $D200 + reg"""
    base = 1773447 / 28          # PAL, 64 kHz clock

    def init(self, s):
        s.w(0x08, 0x00, True)    # AUDCTL
        s.w(0x0F, 0x03, True)    # SKCTL
        for r in (1, 3, 5, 7):
            s.w(r, 0xA0, True)

    def frame(self, s, ch):
        for part, reg in (('lead', 0), ('bass', 2)):
            note, age, i = ch.get(part, (None, 0, 0))
            if note is None:
                s.w(reg + 1, 0xA0)
                continue
            f = round(self.base / (2 * hz(note))) - 1
            assert 0 <= f < 256, note
            s.w(reg, f)
            s.w(reg + 1, 0xA0 | (envelope(age, 10, 6, 4) if part == 'lead' else (8 if age < 10 else 0)))
        note, age, i = ch.get('hat', (None, 0, 0))
        if note is None or age > 4:
            s.w(5, 0x80)
        else:
            s.w(4, 0x02 if i % 2 == 0 else 0x00)
            s.w(5, 0x80 | max(0, (8 if i % 2 == 0 else 5) - age * 2))

    def silence(self, s):
        for r in (1, 3, 5):
            s.w(r, 0xA0)


class HuC:
    """PC Engine HuC6280: channel 0 = lead, 1 = bass, 4 = hat (noise). Registers $0800 + reg; reg 0 selects the channel"""
    SAW = [k for k in range(0, 32)]
    TRI = [min(k, 31 - k) * 2 for k in range(32)]

    def init(self, s):
        s.w(0x01, 0xFF, True)
        for chn, wave in ((0, [31 if k < 16 else 0 for k in range(32)]), (1, self.TRI), (4, self.SAW)):
            s.w(0x00, chn, True)
            s.w(0x04, 0x40, True)
            s.w(0x04, 0x00, True)
            for v in wave:
                s.w(0x06, v, True)
            s.w(0x05, 0xFF, True)
        self.sel = None

    def frame(self, s, ch):
        for part, chn in (('lead', 0), ('bass', 1)):
            note, age, i = ch.get(part, (None, 0, 0))
            want = []
            if note is None:
                want.append((0x04, 0x80))
            else:
                p = round(3579545 / (32 * hz(note)))
                want += [(0x02, p & 0xFF), (0x03, p >> 8)]
                want.append((0x04, 0x80 | (envelope(age, 31, 20, 2) if part == 'lead' else (28 if age < 13 else 0))))
            self.channel(s, chn, want)
        note, age, i = ch.get('hat', (None, 0, 0))
        if note is None or age > 5:
            self.channel(s, 4, [(0x04, 0x80)])
        else:
            self.channel(s, 4, [(0x07, 0x80 | (0x1F if i % 2 == 0 else 0x1A)),
                                (0x04, 0x80 | max(0, (26 if i % 2 == 0 else 18) - age * 4))])

    def channel(self, s, chn, writes):
        """The shadow is per channel: (channel, reg)"""
        for reg, value in writes:
            key = 0x100 * (chn + 1) + reg
            if s.shadow.get(key) != value:
                if self.sel != chn:
                    s.w(0x00, chn, True)
                    self.sel = chn
                s.w(reg, value, True)
                s.shadow[key] = value

    def silence(self, s):
        for chn in (0, 1, 4):
            self.channel(s, chn, [(0x04, 0x80)])


# ---------------------------------------------------------------------------------------------------------------------
# A small assembler: machine code as bytes, with labels
# ---------------------------------------------------------------------------------------------------------------------

def assemble(origin, items):
    """items: ints (bytes), ('L', name) a label, ('w', name) 16 bits little-endian, ('r', name) 8-bit relative branch,
    ('lo', name), ('hi', name); a name may be 'label+3'. Returns (bytes, labels)"""
    def size(it):
        if isinstance(it, int):
            return 1
        return {'L': 0, 'w': 2, 'r': 1, 'lo': 1, 'hi': 1}[it[0]]
    labels, at = {}, origin
    for it in items:
        if isinstance(it, tuple) and it[0] == 'L':
            labels[it[1]] = at
        at += size(it)

    def value(name):
        if '+' in name:
            a, b = name.split('+')
            return labels[a] + int(b)
        return labels[name]
    out, at = bytearray(), origin
    for it in items:
        if isinstance(it, int):
            out.append(it)
        elif it[0] == 'w':
            out += struct.pack('<H', value(it[1]))
        elif it[0] == 'r':
            d = value(it[1]) - (at + 1)
            assert -128 <= d <= 127, it
            out.append(d & 0xFF)
        elif it[0] == 'lo':
            out.append(value(it[1]) & 0xFF)
        elif it[0] == 'hi':
            out.append(value(it[1]) >> 8)
        at += size(it)
    return bytes(out), labels


def tables(streams):
    """Pointer tables (start, loop) and the streams, as assembler items"""
    items = [('L', 'starts')] + [('w', f's{k}') for k in range(len(streams))]
    items += [('L', 'loops')] + [('w', f's{k}+{loop}') for k, (_, loop) in enumerate(streams)]
    for k, (data, _) in enumerate(streams):
        items += [('L', f's{k}')] + list(data)
    return items


def player_6502(port, zp, count):
    """6502 / HuC6280: init (A = song), play. Writes to port + reg. zp: two pointers in zero page"""
    p, l = zp, zp + 2
    init = [('L', 'init'), 0xC9, count, 0x90, 0x02, 0xA9, 0x00,  # CMP #count; BCC +2; LDA #0
            0x0A, 0xAA,                                              # ASL A; TAX
            0xBD, ('w', 'starts'), 0x85, p, 0xBD, ('w', 'starts+1'), 0x85, p + 1,
            0xBD, ('w', 'loops'), 0x85, l, 0xBD, ('w', 'loops+1'), 0x85, l + 1]
    play = [('L', 'play'), 0xA0, 0x00,                               # LDY #0
            ('L', 'next'), 0xB1, p, 0xC9, 0xFF, 0xF0, ('r', 'done'),  # LDA (p),Y; CMP #$FF; BEQ done
            0xC9, 0xFE, 0xF0, ('r', 'again'),                        # CMP #$FE; BEQ again
            0xAA, 0xC8, 0xB1, p, 0x9D, port & 0xFF, port >> 8, 0xC8,  # TAX; INY; LDA (p),Y; STA port,X; INY
            0x4C, ('w', 'next'),                                     # JMP next
            ('L', 'done'), 0xC8, 0x98, 0x18, 0x65, p, 0x85, p,       # INY; TYA; CLC; ADC p; STA p
            0x90, 0x02, 0xE6, p + 1, 0x60,                           # BCC +2; INC p+1; RTS
            ('L', 'again'), 0xA5, l, 0x85, p, 0xA5, l + 1, 0x85, p + 1, 0x4C, ('w', 'play')]
    return init, play


def player_z80(out_reg, out_data, ram, count):
    """Z80: init (A = song), play. out_reg / out_data: code that writes A as register / data"""
    p, l = ram, ram + 2
    init = [('L', 'init'), 0xFE, count, 0x38, 0x01, 0xAF,           # CP count; JR C,+1; XOR A
            0x87, 0x5F, 0x16, 0x00,                                  # ADD A,A; LD E,A; LD D,0
            0x21, ('w', 'starts'), 0x19, 0x7E, 0x23, 0x66, 0x6F, 0x22, p & 0xFF, p >> 8,   # LD HL,starts; ADD HL,DE; LD HL,(HL); LD (p),HL
            0x21, ('w', 'loops'), 0x19, 0x7E, 0x23, 0x66, 0x6F, 0x22, l & 0xFF, l >> 8, 0xC9]
    play = [('L', 'play'), 0x2A, p & 0xFF, p >> 8,                   # LD HL,(p)
            ('L', 'next'), 0x7E, 0x23, 0xFE, 0xFF, 0x28, ('r', 'done'),  # LD A,(HL); INC HL; CP $FF; JR Z,done
            0xFE, 0xFE, 0x28, ('r', 'again')] + out_reg + [         # CP $FE; JR Z,again
            0x7E, 0x23] + out_data + [0x18, ('r', 'next'),           # LD A,(HL); INC HL; ...; JR next
            ('L', 'done'), 0x22, p & 0xFF, p >> 8, 0xC9,             # LD (p),HL; RET
            ('L', 'again'), 0x2A, l & 0xFF, l >> 8, 0x18, ('r', 'next')]
    return init, play


def player_gb(ram, count):
    """Game Boy (SM83): init (A = song), play. Writes to $FF00 + reg"""
    p, l = ram, ram + 2
    init = [('L', 'init'), 0xFE, count, 0x38, 0x01, 0xAF,           # CP count; JR C,+1; XOR A
            0x87, 0x5F, 0x16, 0x00, 0x21, ('w', 'starts'), 0x19,     # ADD A,A; LD E,A; LD D,0; LD HL,starts; ADD HL,DE
            0x2A, 0xEA, p & 0xFF, p >> 8, 0x7E, 0xEA, (p + 1) & 0xFF, (p + 1) >> 8,   # LD A,(HL+); LD (p),A; LD A,(HL); LD (p+1),A
            0x21, ('w', 'loops'), 0x19,
            0x2A, 0xEA, l & 0xFF, l >> 8, 0x7E, 0xEA, (l + 1) & 0xFF, (l + 1) >> 8, 0xC9]
    play = [('L', 'play'), 0xFA, p & 0xFF, p >> 8, 0x6F, 0xFA, (p + 1) & 0xFF, (p + 1) >> 8, 0x67,  # HL = (p)
            ('L', 'next'), 0x2A, 0xFE, 0xFF, 0x28, ('r', 'done'),   # LD A,(HL+); CP $FF; JR Z,done
            0xFE, 0xFE, 0x28, ('r', 'again'),
            0x4F, 0x2A, 0xE2, 0x18, ('r', 'next'),                   # LD C,A; LD A,(HL+); LD ($FF00+C),A; JR next
            ('L', 'done'), 0x7D, 0xEA, p & 0xFF, p >> 8, 0x7C, 0xEA, (p + 1) & 0xFF, (p + 1) >> 8, 0xC9,
            ('L', 'again'), 0xFA, l & 0xFF, l >> 8, 0x6F, 0xFA, (l + 1) & 0xFF, (l + 1) >> 8, 0x67, 0x18, ('r', 'next')]
    return init, play


def text(s, n):
    b = s.encode('ascii')[:n - 1]
    return b + bytes(n - len(b))


# ---------------------------------------------------------------------------------------------------------------------
# Formats
# ---------------------------------------------------------------------------------------------------------------------

def make_nsf():
    streams = [song_stream(Nes(), t, 60.0988) for t in TUNES]
    init, play = player_6502(0x4000, 0x00, len(TUNES))
    code, lab = assemble(0x8000, init + [0x60] + play + tables(streams))
    head = b'NESM\x1a' + bytes([1, len(TUNES), 1]) + struct.pack('<HHH', 0x8000, lab['init'], lab['play'])
    head += text('Kaguva Theme', 32) + text(AUTHOR, 32) + text(COPYRIGHT, 32)
    head += struct.pack('<H', 16639) + bytes(8) + struct.pack('<H', 19997) + bytes([0, 0]) + bytes(4)
    assert len(head) == 128
    return head + code, code, lab


def make_nsfe():
    _, code, lab = make_nsf()

    def chunk(tag, data):
        return struct.pack('<I', len(data)) + tag + data
    info = struct.pack('<HHH', 0x8000, lab['init'], lab['play']) + bytes([0, 0, len(TUNES), 0])
    auth = b'\0'.join(x.encode() for x in [GAME, AUTHOR, COPYRIGHT, 'make_chips.py']) + b'\0'
    tlbl = b''.join(t['name'].encode() + b' (NSFe)\0' for t in TUNES)
    time = b''.join(struct.pack('<i', round(sum(n for _, n in t['lead']) * EIGHTH * 1000)) for t in TUNES)
    fade = struct.pack('<ii', 2000, 0)
    return b'NSFE' + chunk(b'INFO', info) + chunk(b'DATA', code) + chunk(b'auth', auth) + chunk(b'tlbl', tlbl) + \
        chunk(b'time', time) + chunk(b'fade', fade) + chunk(b'NEND', b'')


def make_gbs():
    streams = [song_stream(Gb(), t, 59.7275) for t in TUNES]
    init, play = player_gb(0xC000, len(TUNES))
    code, lab = assemble(0x0470, init + play + tables(streams))
    head = b'GBS' + bytes([1, len(TUNES), 1]) + struct.pack('<HHHH', 0x0470, lab['init'], lab['play'], 0xFFFE)
    head += bytes([0, 0]) + text('Kaguva Theme (GBS)', 32) + text(AUTHOR, 32) + text(COPYRIGHT, 32)
    assert len(head) == 0x70
    return head + code


def make_kss():
    streams = [song_stream(Psg(1789772.5), t, 59.92) for t in TUNES]
    init, play = player_z80([0xD3, 0xA0], [0xD3, 0xA1], 0xC000, len(TUNES))
    code, lab = assemble(0x4000, init + play + tables(streams))
    head = b'KSSX' + struct.pack('<HHHH', 0x4000, len(code), lab['init'], lab['play']) + bytes([0, 0, 0x10, 0x00])
    ext = struct.pack('<I', len(code)) + bytes(4) + struct.pack('<HH', 0, len(TUNES) - 1) + bytes(4)
    return head + ext + code


def make_ay():
    """ZX Spectrum AY: one song entry per tune, each with its own init"""
    streams = [song_stream(Psg(1773450), t, 50.08) for t in TUNES]
    out_reg = [0x01, 0xFD, 0xFF, 0xED, 0x79]     # LD BC,$FFFD; OUT (C),A
    out_data = [0x06, 0xBF, 0xED, 0x79]          # LD B,$BF; OUT (C),A
    init, play = player_z80(out_reg, out_data, 0xC000, len(TUNES))
    inits = []
    for k in range(len(TUNES)):
        inits += [('L', f'init{k}'), 0x3E, k, 0xC3, ('w', 'init')]   # LD A,k; JP init
    code, lab = assemble(0x8000, inits + init + play + tables(streams))

    # The file, with big-endian pointers relative to where each one is
    parts = {}
    blob = bytearray(b'ZXAYEMUL' + bytes([0, 0]) + bytes(2) + bytes(2) + bytes(2) + bytes([len(TUNES) - 1, 0]) + bytes(2))
    fixups = []   # (position of the pointer, name of the target)

    def ptr(at, name):
        fixups.append((at, name))

    def place(name, data):
        parts[name] = len(blob)
        blob.extend(data)
    ptr(12, 'author')
    ptr(14, 'misc')
    ptr(18, 'songs')
    place('songs', bytes(4 * len(TUNES)))
    for k, t in enumerate(TUNES):
        ptr(parts['songs'] + 4 * k, f'name{k}')
        ptr(parts['songs'] + 4 * k + 2, f'data{k}')
    for k, t in enumerate(TUNES):
        length = round(sum(n for _, n in t['lead']) * EIGHTH * 50)
        place(f'data{k}', bytes([0, 1, 2, 3]) + struct.pack('>HH', length, 100) + bytes([0, 0]) + bytes(4))
        ptr(parts[f'data{k}'] + 10, f'points{k}')
        ptr(parts[f'data{k}'] + 12, 'blocks')
        place(f'points{k}', struct.pack('>HHH', 0xF000, lab[f'init{k}'], lab['play']))
    place('blocks', struct.pack('>HH', 0x8000, len(code)) + bytes(2) + bytes(2) + bytes(8))
    ptr(parts['blocks'] + 4, 'code')
    for k, t in enumerate(TUNES):
        place(f'name{k}', t['name'].encode() + b' (AY)\0')
    place('author', AUTHOR.encode() + b'\0')
    place('misc', ('Made by make_chips.py. ' + COPYRIGHT).encode() + b'\0')
    place('code', code)
    for at, name in fixups:
        blob[at:at + 2] = struct.pack('>h', parts[name] - at)
    return bytes(blob)


def make_sap():
    streams = [song_stream(Pokey(), t, 49.86) for t in TUNES]
    init, play = player_6502(0xD200, 0x80, len(TUNES))
    code, lab = assemble(0x4000, init + [0x60] + play + tables(streams))
    head = ('SAP\r\nAUTHOR "%s"\r\nNAME "Kaguva Theme (SAP)"\r\nDATE "2026"\r\nSONGS %d\r\nDEFSONG 0\r\nTYPE B\r\n'
            'INIT %04X\r\nPLAYER %04X\r\n' % (AUTHOR, len(TUNES), lab['init'], lab['play'])).encode()
    return head + b'\xff\xff' + struct.pack('<HH', 0x4000, 0x4000 + len(code) - 1) + code


def make_hes():
    """PC Engine: the code is bank 0, seen at $E000 (MPR7). The VDC's vertical blank interrupt calls play"""
    streams = [song_stream(HuC(), t, 59.83) for t in TUNES]
    init, play = player_6502(0x0800, 0x00, len(TUNES))
    setup = [0xA9, 0x05, 0x8D, 0x00, 0x00,        # LDA #5; STA $0000 (VDC register 5)
             0xA9, 0x08, 0x8D, 0x02, 0x00,        # LDA #8; STA $0002 (vertical blank interrupt on)
             0xA9, 0x05, 0x8D, 0x02, 0x14,        # LDA #5; STA $1402 (only the VDC interrupt)
             0x58, 0x60]                          # CLI; RTS
    irq = [('L', 'irq'), 0x48, 0xDA, 0x5A, 0xAD, 0x00, 0x00, 0x20, ('w', 'play'), 0x7A, 0xFA, 0x68, 0x40]
    code, lab = assemble(0xE000, init + setup + irq + play + tables(streams))
    assert len(code) <= 0x1FF6
    data = bytearray(code + bytes(0x2000 - len(code)))
    for k, at in enumerate(range(0x1FF6, 0x2000, 2)):
        data[at:at + 2] = struct.pack('<H', lab['init'] if at == 0x1FFE else lab['irq'])
    head = b'HESM' + bytes([0, 0]) + struct.pack('<H', lab['init']) + bytes([0xFF, 0xF8, 0, 0, 0, 0, 0, 0])
    head += b'DATA' + struct.pack('<III', len(data), 0, 0)
    return head + bytes(data)


def make_spc():
    """SNES: SPC700 code at $0200 streams DSP writes, one frame per timer 0 tick (8000 / 133 = 60.15 Hz)"""
    tune = TUNES[0]
    s = Stream()
    kof = [0]

    def note_on(v, note):
        p = round(hz(note) * 4096 * 32 / 32000)
        s.w(0x10 * v + 2, p & 0xFF)
        s.w(0x10 * v + 3, p >> 8)
        kof[0] &= ~(1 << v)
        s.w(0x5C, kof[0], True)
        s.w(0x4C, 1 << v, True)

    def note_off(v):
        if not kof[0] & (1 << v):
            kof[0] |= 1 << v
            s.w(0x5C, kof[0], True)
    s.end_frame()
    fr, count = frames(tune, 8000 / 133)
    for f in range(count):
        for part, v in (('lead', 0), ('bass', 1), ('hat', 2)):
            note, age, i = fr[f].get(part, (None, 0, 0))
            if note is None:
                note_off(v)
            elif age == 0:
                if part == 'hat':
                    s.w(0x20, 0x40 if i % 2 == 0 else 0x24, True)
                    s.w(0x21, 0x40 if i % 2 == 0 else 0x24, True)
                    note_on(v, 60)
                else:
                    note_on(v, note)
            elif part == 'bass' and age == 13:
                note_off(v)
        s.end_frame()
    stream, loop = s.encode(1)

    prog = [0x8F, 133, 0xFA,                      # MOV $FA,#133   timer 0 target
            0x8F, 0x01, 0xF1,                     # MOV $F1,#$01   timer 0 on
            0x8F, ('lo', 'stream'), 0x00, 0x8F, ('hi', 'stream'), 0x01,
            ('L', 'frame'), 0xE4, 0xFD, 0xF0, ('r', 'frame'),       # MOV A,$FD; BEQ frame
            0x8D, 0x00,                                              # MOV Y,#0
            ('L', 'next'), 0xF7, 0x00, 0x68, 0xFF, 0xF0, ('r', 'done'),   # MOV A,[$00]+Y; CMP A,#$FF; BEQ done
            0x68, 0xFE, 0xF0, ('r', 'again'),
            0xC4, 0xF2, 0xFC, 0xF7, 0x00, 0xC4, 0xF3, 0xFC, 0x2F, ('r', 'next'),   # MOV $F2,A; INC Y; MOV A,[$00]+Y; MOV $F3,A; INC Y; BRA next
            ('L', 'done'), 0xFC, 0xDD, 0x60, 0x84, 0x00, 0xC4, 0x00, 0x90, ('r', 'frame'),  # INC Y; MOV A,Y; CLRC; ADC A,$00; MOV $00,A; BCC frame
            0xAB, 0x01, 0x2F, ('r', 'frame'),                        # INC $01; BRA frame
            ('L', 'again'), 0x8F, ('lo', f'stream+{loop}'), 0x00, 0x8F, ('hi', f'stream+{loop}'), 0x01, 0x2F, ('r', 'frame'),
            ('L', 'stream')] + list(stream)
    code, lab = assemble(0x0200, prog)
    assert 0x0200 + len(code) < 0xEF00
    ram = bytearray(0x10000)
    ram[0x0200:0x0200 + len(code)] = code
    # a square wave of 32 samples: two BRR blocks, looped
    ram[0x0300:0x0304] = struct.pack('<HH', 0x0400, 0x0400)
    ram[0x0400:0x0412] = bytes([0xB0] + [0x77] * 8 + [0xB3] + [0x99] * 8)
    ram[0xF0] = 0x0A
    ram[0xF1] = 0x00
    dsp = bytearray(128)
    for v, (vol, adsr1, adsr2) in enumerate([(0x50, 0x8F, 0xEA), (0x60, 0x8F, 0xF0), (0x30, 0xFF, 0x1F)]):
        dsp[0x10 * v + 0] = vol
        dsp[0x10 * v + 1] = vol
        dsp[0x10 * v + 4] = 0
        dsp[0x10 * v + 5] = adsr1
        dsp[0x10 * v + 6] = adsr2
    dsp[0x0C] = dsp[0x1C] = 0x7F
    dsp[0x3D] = 0x04          # voice 2 plays noise
    dsp[0x5D] = 0x03          # sample directory at $0300
    dsp[0x6C] = 0x20 | 0x1C   # echo writes off; noise clock
    dsp[0x6D] = 0xFF
    head = bytearray(0x100)
    head[0:33] = b'SNES-SPC700 Sound File Data v0.30'
    head[33:37] = bytes([0x1A, 0x1A, 0x1A, 30])
    head[0x25:0x2C] = struct.pack('<H', 0x0200) + bytes([0, 0, 0, 0x02, 0xEF])
    head[0x2E:0x4E] = text('Kaguva Theme (SPC)', 32)
    head[0x4E:0x6E] = text(GAME, 32)
    head[0x6E:0x7E] = text('make_chips.py', 16)
    head[0x7E:0x9E] = text(COPYRIGHT, 32)
    head[0x9E:0xA9] = text('12/25/2026', 11)
    head[0xA9:0xAC] = b'016'
    head[0xAC:0xB1] = b'2000\0'      # libgme reads 4 digits
    head[0xB1:0xD1] = text(AUTHOR, 32)
    return bytes(head) + bytes(ram) + bytes(dsp) + bytes(64) + bytes(64)


# --- Sega: logs of chip writes ---------------------------------------------------------------------------------------

def ym2612_fnum(f):
    for block in range(8):
        fnum = round(f * 144 * (1 << 20) / 7670453 / 2 ** (block - 1))
        if fnum < 2048:
            return block, fnum
    raise ValueError(f)


def sega_log(tune, fm, rate=60):
    """For each frame, a list of ('fm', port, reg, value) / ('psg', value). fm: 'ym2612' (lead and bass on FM) or 'psg' (all on
    the PSG, as a Master System). The hat is the PSG's noise. (libgme 0.6.6 has no YM2413 for VGM, so no OPLL file)"""
    out = []
    init = []
    if fm == 'ym2612':
        init += [('fm', 0, 0x22, 0), ('fm', 0, 0x27, 0), ('fm', 0, 0x2B, 0)]
        for chn, (mul2, tl2) in enumerate([(2, 0x28), (1, 0x7F)]):
            for slot, (mul, tl) in zip((0, 8, 4, 12), [(1, 0x7F), (mul2, tl2), (1, 0x7F), (1, 0x12)]):
                for reg, value in ((0x30, mul), (0x40, tl), (0x50, 0x1F), (0x60, 0x06), (0x70, 0x02), (0x80, 0x27)):
                    init.append(('fm', 0, reg + slot + chn, value))
            init += [('fm', 0, 0xB0 + chn, 0x07), ('fm', 0, 0xB4 + chn, 0xC0)]
    init += [('psg', 0x9F), ('psg', 0xBF), ('psg', 0xDF), ('psg', 0xFF), ('psg', 0xE4)]
    out.append(init)
    fr, count = frames(tune, rate)
    for f in range(count):
        w = []
        for part, chn in (('lead', 0), ('bass', 1)):
            note, age, i = fr[f].get(part, (None, 0, 0))
            off = note is None and age == 0 or part == 'bass' and age == 13
            if fm == 'ym2612':
                if off:
                    w.append(('fm', 0, 0x28, chn))
                elif note is not None and age == 0:
                    block, fnum = ym2612_fnum(hz(note))
                    w += [('fm', 0, 0x28, chn), ('fm', 0, 0xA4 + chn, block << 3 | fnum >> 8), ('fm', 0, 0xA0 + chn, fnum & 0xFF),
                          ('fm', 0, 0x28, 0xF0 | chn)]
            else:   # Master System: the PSG's tone channels 0 and 1
                if off or note is None:
                    w.append(('psg', 0x9F | chn << 5))
                else:
                    if age == 0:
                        n = min(1023, round(3579545 / (32 * hz(note))))
                        w += [('psg', 0x80 | chn << 5 | (n & 0x0F)), ('psg', n >> 4)]
                    att = min(15, age // 4 + 1) if part == 'lead' else 2
                    if age == 0 or (part == 'lead' and age % 4 == 0 and att <= 6):
                        w.append(('psg', 0x90 | chn << 5 | min(att, 6)))
        note, age, i = fr[f].get('hat', (None, 0, 0))
        if note is not None and age <= 6:
            if age == 0:
                w.append(('psg', 0xE4 if i % 2 == 0 else 0xE5))
            w.append(('psg', 0xF0 | min(15, (2 if i % 2 == 0 else 6) + age * 2)))
        elif note is None and age == 0:
            w.append(('psg', 0xFF))
        out.append(w)
    return out


def utf16(s):
    return s.encode('utf-16-le') + b'\0\0'


def make_vgm(fm, title):
    tune = TUNES[0]
    log = sega_log(tune, fm)
    data, loop_at, samples, loop_samples = bytearray(), 0, 0, 0
    for k, frame in enumerate(log):
        if k == 1:
            loop_at = len(data)
            loop_samples = samples
        for e in frame:
            if e[0] == 'fm':
                data += bytes([0x52 + e[1], e[2], e[3]])
            else:
                data += bytes([0x50, e[1]])
        if k > 0:
            data.append(0x62)
            samples += 735
    data.append(0x66)
    loop_samples = samples - loop_samples
    gd3_text = b''.join(utf16(x) for x in [title, '', GAME, '', 'Sega Mega Drive / Genesis' if fm == 'ym2612' else 'Sega Master System',
                                            '', AUTHOR, '', '2026/12/25', 'make_chips.py', COPYRIGHT])
    gd3 = b'Gd3 ' + struct.pack('<II', 0x100, len(gd3_text)) + gd3_text
    head = bytearray(0x40)
    head[0:4] = b'Vgm '
    total = 0x40 + len(data) + len(gd3)
    struct.pack_into('<IIII', head, 4, total - 4, 0x150, 3579545, 0)
    struct.pack_into('<IIII', head, 0x14, 0x40 + len(data) - 0x14, samples, 0x40 + loop_at - 0x1C, loop_samples)
    struct.pack_into('<IHB', head, 0x24, 60, 0x0009, 16)
    struct.pack_into('<II', head, 0x2C, 7670453 if fm == 'ym2612' else 0, 0)
    struct.pack_into('<I', head, 0x34, 0x40 - 0x34)
    return bytes(head) + bytes(data) + gd3


def make_gym():
    """GYMX: a header with titles, then commands (1/2 = YM2612 port 0/1, 3 = PSG, 0 = wait 1/60 s). It loops after frame 0"""
    out = bytearray()
    out += b'GYMX' + text('Kaguva Theme (GYM)', 32) + text(GAME, 32) + text(COPYRIGHT, 32) + text('make_chips.py', 32)
    out += text('make_chips.py', 32) + text('Made by make_chips.py for GMChiptune', 256) + struct.pack('<II', 1, 0)
    assert len(out) == 428
    for k, frame in enumerate(sega_log(TUNES[0], 'ym2612')):
        for e in frame:
            if e[0] == 'fm':
                out += bytes([1 + e[1], e[2], e[3]])
            else:
                out += bytes([3, e[1]])
        out.append(0)
    return bytes(out)


def make_m3u():
    """A playlist for the NSF: own titles and times (libgme's extended m3u)"""
    return ('# GMChiptune test playlist (made by make_chips.py, CC0)\n'
            'ct_theme.nsf::NSF,1,Theme from the playlist,0:16,,2\n'
            'ct_theme.nsf::NSF,2,Jingle from the playlist,0:02,,0\n').encode()


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    nsf, _, _ = make_nsf()
    vgm = make_vgm('ym2612', 'Kaguva Theme (VGM, YM2612)')
    files = {
        'ct_theme.nsf': nsf,
        'ct_theme.nsfe': make_nsfe(),
        'ct_theme.gbs': make_gbs(),
        'ct_theme.vgm': vgm,
        'ct_theme_sms.vgz': gzip.compress(make_vgm('psg', 'Kaguva Theme (VGZ, Master System)'), 9, mtime=0),
        'ct_theme.gym': make_gym(),
        'ct_theme.spc': make_spc(),
        'ct_theme.hes': make_hes(),
        'ct_theme.kss': make_kss(),
        'ct_theme.ay': make_ay(),
        'ct_theme.sap': make_sap(),
        'ct_theme.m3u': make_m3u(),
    }
    for name, data in files.items():
        (OUT / name).write_bytes(data)
        print(f'{name:22} {len(data):7} bytes')


if __name__ == '__main__':
    main()
