"""Writes the demo's .yy files and GMChiptune.yyp by hand (never gm-cli resourcetool): python tools/gen_demo_yy.py"""
import os, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
G = os.path.join(ROOT, 'source', 'GMChiptune_gml')
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from demo_templates import *

# event file -> (number, type)
EV = {"Create_0": (0, 0), "Step_0": (0, 3), "Draw_0": (0, 8), "Draw_64": (64, 8), "Draw_75": (75, 8), "CleanUp_0": (0, 12)}
d = os.path.join(G, 'objects', 'obj_ct_app')
write(os.path.join(d, 'obj_ct_app.yy'), object_yy('obj_ct_app', [EV[f[:-4]] for f in sorted(os.listdir(d)) if f.endswith('.gml')], None))
SCRIPTS = ["scr_ct_demo", "scr_ct_pages", "scr_ct_room", "scr_ct_scenes", "scr_ct_band", "scr_ct_waves", "scr_ct_run", "scr_ct_tests"]
for s in SCRIPTS:
    write(os.path.join(G, 'scripts', s, s + '.yy'), script_yy(s))
write(os.path.join(G, 'rooms', 'rm_ct_demo', 'rm_ct_demo.yy'), room_yy('rm_ct_demo', ['obj_ct_app']))

res = [("ExtensionCore", "extensions/ExtensionCore/ExtensionCore.yy"), ("GMChiptune", "extensions/GMChiptune/GMChiptune.yy")]
res += [(s, f"scripts/{s}/{s}.yy") for s in ["ExtensionCore_api", "ExtensionCore_exports", "GMChiptune_API", "GMChiptune_Tools"] + SCRIPTS]
res += [(s, f"shaders/{s}/{s}.yy") for s in ["shd_ct_room", "shd_ct_voxel", "shd_ct_glow", "shd_ct_waves"]]
res += [("obj_ct_app", "objects/obj_ct_app/obj_ct_app.yy"), ("rm_ct_demo", "rooms/rm_ct_demo/rm_ct_demo.yy")]
res += [(f, f"fonts/{f}/{f}.yy") for f in ["fnt_ct"]]  # tools/make_fonts.py
files = [(f, n) for f in ["chiptune_room", "chiptune_test"] for n in sorted(os.listdir(os.path.join(G, 'datafiles', f)))]
write(os.path.join(G, 'GMChiptune.yyp'), project_yy('GMChiptune', res, ['rm_ct_demo'], files))
print('ok', len(res), 'resources')
