"""Gom mọi câu cần lồng tiếng trong các kịch bản → voice_lines.json [{id, speaker, text}].
id = md5 của câu (giống GameState.voice_for), file giọng đặt ở assets/voice/<id>.ogg"""
import re, json, hashlib, sys, os
SRC = ["scripts/world/town/town_intro.gd"]
STR = r'"((?:[^"\\]|\\.)*)"'
def unesc(t): return t.replace('\\"', '"').replace('\\n', '\n').replace('\\t', ' ')
out, seen = [], set()
def put(sp, t):
    t = unesc(t).strip()
    if not t or t in seen or set(t) <= set('.…'): return
    seen.add(t)
    out.append({"id": hashlib.md5(t.encode()).hexdigest(), "speaker": sp, "text": t})
for f in SRC:
    s = open(f, encoding='utf-8').read()
    for m in re.finditer(STR, s):
        t = m.group(1)
        if '|' in t:
            sp, tx = t.split('|', 1)
            if len(sp) < 30: put(sp, tx)
    # các khoảng nằm trong "choices": [ ... ] (câu Leon chọn, không lồng tiếng)
    spans = []
    for m in re.finditer(r'"(?:choices|notes)":\s*\[', s):
        d, i = 1, m.end()
        while d and i < len(s):
            d += {'[': 1, ']': -1}.get(s[i], 0); i += 1
        spans.append((m.start(), i))
    for m in re.finditer(r'"text":\s*' + STR, s):
        pos = m.start()
        if any(a0 < pos < b0 for a0, b0 in spans): continue
        st = s.rfind('{', 0, pos)
        head = s[st:pos]
        sm = re.search(r'"speaker":\s*' + STR, head)
        if '"title"' in head or '"style"' in head:
            put("Người kể chuyện", m.group(1))
        else:
            put(sm.group(1) if sm and sm.group(1) else "Leon (nghĩ)", m.group(1))
json.dump(out, open("tools/voice_lines.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(out))
