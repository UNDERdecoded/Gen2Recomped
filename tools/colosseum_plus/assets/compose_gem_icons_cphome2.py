# COLOSSEUM+ (CPLUS-HOMECOMING-2, "-- cphome2"): pack the gem icon frames (render_gem_icons_cphome2.py) into one sheet:
# 18 rows (LegendGems.GEMS order) x 4 turn frames, CELL px each, transparent. Original renders of original models.
#   python compose_gem_icons_cphome2.py <framedir> <out.png> [cell]
import sys, os
from PIL import Image
KEYS = ["rime", "storm", "ember", "magma", "tide", "eon_rose", "eon_azure", "silver", "sky", "boulder", "glacier", "iron",
        "wish", "meteor", "time", "rainbow", "gene", "psyche"]
src, out = sys.argv[1], sys.argv[2]
CELL = int(sys.argv[3]) if len(sys.argv) > 3 else 96
sheet = Image.new("RGBA", (CELL * 4, CELL * len(KEYS)), (0, 0, 0, 0))
for r, k in enumerate(KEYS):
    for c in range(4):
        p = os.path.join(src, "%s_%d.png" % (k, c))
        if os.path.exists(p):
            im = Image.open(p).convert("RGBA")
            if im.size != (CELL, CELL): im = im.resize((CELL, CELL), Image.LANCZOS)
            sheet.paste(im, (c * CELL, r * CELL), im)
sheet.save(out, optimize=True)
print("ICON SHEET", out, os.path.getsize(out))
