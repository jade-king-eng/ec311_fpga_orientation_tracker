#!/bin/bash
# Run from the vga_horizon/ folder:   bash sim/run_sim.sh
# Needs: iverilog, python3 + pillow.  Produces sim/out/*.png and sim/out/montage.png
set -e
cd "$(dirname "$0")/.."
mkdir -p sim/out

SRC="vga_timing.v trig_lut.v horizon_renderer.v vga_horizon.v"

echo "== timing testbench =="
iverilog -g2005 -Wall -o sim/out/tb_timing sim/tb_vga_timing.v vga_timing.v
vvp sim/out/tb_timing | grep -E "PASS|FAIL"

echo "== frame captures =="
iverilog -g2005 -Wall -o sim/out/tb_frame sim/tb_vga_horizon.v $SRC

# name:pitch:roll
POSES="level:0:0 pitch_up75:75:0 pitch_dn75:-75:0 roll_r30:0:30 roll_l45:0:-45 combo:15:-25 roll_r90:0:90 inverted:0:170"
for p in $POSES; do
    IFS=: read name pitch roll <<< "$p"
    vvp sim/out/tb_frame +PITCH=$pitch +ROLL=$roll +OUT=sim/out/$name.ppm | grep -E "pitch=|FAIL" &
done
wait

python3 - <<'EOF'
from PIL import Image, ImageDraw
import glob, os
names = "level pitch_up75 pitch_dn75 roll_r30 roll_l45 combo roll_r90 inverted".split()
ims = []
for n in names:
    im = Image.open(f"sim/out/{n}.ppm"); im.save(f"sim/out/{n}.png")
    ims.append((n, im))
w, h = 320, 240
M = Image.new("RGB", (w*4, (h+18)*2), (30, 30, 30))
d = ImageDraw.Draw(M)
for i, (n, im) in enumerate(ims):
    cx, cy = (i % 4) * w, (i // 4) * (h + 18)
    M.paste(im.resize((w, h)), (cx, cy + 18))
    d.text((cx + 6, cy + 3), n, fill=(255, 255, 255))
M.save("sim/out/montage.png")
print("wrote sim/out/montage.png")
EOF
