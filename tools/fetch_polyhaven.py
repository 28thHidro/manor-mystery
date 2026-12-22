"""Tải model CC0 từ Poly Haven (bản 1k glTF) vào assets/models/props/<id>/.
Dùng curl vì urllib bị chặn 403. Chạy: python3 tools/fetch_polyhaven.py id1 id2 ..."""
import json, os, subprocess, sys
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'models', 'props')
def get(url, path=None):
    args = ['curl', '-sfL', '--retry', '3', url]
    if path:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        subprocess.run(args + ['-o', path], check=True)
    else:
        return subprocess.run(args, check=True, capture_output=True).stdout
for mid in sys.argv[1:]:
    d = os.path.join(OUT, mid)
    if os.path.exists(os.path.join(d, mid + '.gltf')):
        print('have', mid); continue
    try:
        files = json.loads(get('https://api.polyhaven.com/files/' + mid))
        g = files['gltf']['1k']['gltf']
        get(g['url'], os.path.join(d, mid + '.gltf'))
        for rel, info in g.get('include', {}).items():
            get(info['url'], os.path.join(d, rel))
        size = sum(os.path.getsize(os.path.join(r, f)) for r, _, fs in os.walk(d) for f in fs)
        print('ok', mid, round(size / 1e6, 2), 'MB')
    except Exception as e:
        print('FAIL', mid, e)
