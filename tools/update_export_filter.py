"""Cập nhật include_filter trong export_presets.cfg theo các đồ vật/texture mà town.gd thật sự dùng.
Chạy lại mỗi khi thêm prop mới vào thị trấn: python3 tools/update_export_filter.py"""
import re, os
src = open('scripts/world/town/town.gd').read() + open('scripts/world/town/town_intro.gd').read()
have = set(os.listdir('assets/models/props'))
used = sorted(p for p in set(re.findall(r'"([A-Za-z0-9_]+)"', src)) if p in have)
acg = sorted(set(re.findall(r'"((?:PavingStones|Bricks|RoofingTiles|Plaster|PaintedPlaster|Wood|WoodFloor|WoodSiding|Grass|Gravel)\d+[A-Z]?)"', src)))
inc = ["assets/sky/*", "assets/models/characters/*/*.res", "assets/models/characters/*/*.scn", "assets/models/characters/*/*.png"] \
    + ["assets/models/props/%s/*" % p for p in used] + ["assets/textures/acg/%s_*" % a for a in acg] \
    + ["assets/fonts/*", "assets/audio/*", "assets/voice/*", "assets/icons/*", "assets/textures/vn/*", "scripts/*"]
s = open('export_presets.cfg').read()
s = re.sub(r'include_filter="[^"]*"', 'include_filter="%s"' % ", ".join(inc), s)
open('export_presets.cfg', 'w').write(s)
print(len(used), "props")
