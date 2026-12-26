#!/bin/bash
# Compiles the demo for Linux on the Windows PC (no Linux GameMaker needed) and runs its autotest in the Ubuntu machine's
# desktop with its `lxrun` helper. Build libGMChiptune.so and libgme.so first (ct_build.sh) and copy them into extensions/GMChiptune.
#     bash tools/linux/run_linux.sh [output folder]
cd "$(dirname "$0")/../.." || exit 1
OUT="${1:-_work/linux}"; rm -rf "$OUT"; mkdir -p "$OUT"; W='C:\gmwork\gmchiptune\lin'
ssh windowspc "(if exist $W rmdir /s /q $W) & mkdir $W\\src $W\\tools" >/dev/null 2>&1
tar cf - -C source --exclude=out --exclude=third_party --exclude=src --exclude=code_gen --exclude='*.zip' --exclude='*.dll' --exclude='*.dylib' GMChiptune_gml \
  | ssh windowspc "cd /d $W\\src && tar xmf -" 2>/dev/null
# the runtime's Linux runner, from this machine's runtime when the PC's has no Linux module
LR=$(ls /c/ProgramData/GameMakerStudio2/Cache/runtimes/runtime-2024.14.4.268/linux/runner.zip 2>/dev/null)
[ -n "$LR" ] && scp -q "$LR" "windowspc:C:/gmwork/gmchiptune/linux_runner.zip" 2>/dev/null
scp -q tools/linux/compile_on_pc.sh "windowspc:C:/gmwork/gmchiptune/lin/tools/" 2>/dev/null
ssh windowspc '"C:\Program Files\Git\bin\bash.exe" /c/gmwork/gmchiptune/lin/tools/compile_on_pc.sh' 2>/dev/null
ssh windowspc "type $W\\lx.tar" 2>/dev/null | ssh ubuntuvm 'rm -rf ~/run/gmchiptune; mkdir -p ~/run/gmchiptune && tar xf - -C ~/run/gmchiptune && chmod +x ~/run/gmchiptune/GMChiptune && echo GMChiptune > ~/run/gmchiptune/.program' 2>/dev/null
ssh ubuntuvm 'LXRUN_TIMEOUT=600 lxrun gmchiptune GMCHIPTUNE_AUTOTEST=1 </dev/null' > "$OUT/linux.txt" 2>/dev/null
grep -v "  sum " "$OUT/linux.txt" | tail -30 | cut -c1-300
ssh ubuntuvm 'cd ~/.config/GMChiptune && tar cf - gmchiptune_autotest_*' 2>/dev/null | tar xf - -C "$OUT"
ssh ubuntuvm 'rm -rf ~/run/gmchiptune ~/.config/GMChiptune' 2>/dev/null; ssh windowspc "rmdir /s /q $W" >/dev/null 2>&1
