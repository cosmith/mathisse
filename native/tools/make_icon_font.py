"""Builds assets/fonts/icons.ttf: the Material Symbols Rounded icons the app uses (filled,
semi-bold), as a small static font. Icons are drawn with their codepoints (see UI.ICONS).

    npm pack material-symbols && tar xzf material-symbols-*.tgz
    python3 tools/make_icon_font.py package/material-symbols-rounded.woff2
"""
import sys
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
from fontTools import subset

NAMES = """home arrow_back settings add pause play_arrow volume_up volume_off map house storefront
family_restroom lock star check close delete backspace content_copy content_paste share download
swap_horiz casino refresh construction pets face swords featured_seasonal_and_gifts flutter_dash
palette school timer bedtime celebration person hourglass_top bolt redeem check_circle undo upload
trophy rotate_right touch_app info sync history_edu replay waving_hand lock_open favorite""".split()

src = sys.argv[1]
font = TTFont(src)
rev = {}
for cp, g in font.getBestCmap().items():
    rev.setdefault(g, cp)
missing = [n for n in NAMES if n not in rev]
if missing:
    print("missing:", missing)
font = instancer.instantiateVariableFont(font, {"FILL": 1, "GRAD": 0, "opsz": 48, "wght": 600})
opts = subset.Options()
opts.layout_features = []
opts.flavor = None
sub = subset.Subsetter(opts)
sub.populate(unicodes=[rev[n] for n in NAMES if n in rev])
sub.subset(font)
font.save("assets/fonts/icons.ttf")
for n in NAMES:
    if n in rev:
        print(f'\t"{n}": 0x{rev[n]:x},')
