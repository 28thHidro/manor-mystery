"""Tải MỘT file nằm trong một file .zip rất lớn trên mạng, chỉ lấy đúng phần byte cần thiết (HTTP Range).
Dùng để lấy templates/ios.zip (~190 MB) trong bộ export templates của Godot (~1,35 GB).
Chạy: python3 tools/fetch_zip_member.py <url> <tên trong zip> <file ra>"""
import struct, subprocess, sys, zlib

url, member, out = sys.argv[1], sys.argv[2], sys.argv[3]


def curl(args):
    for attempt in range(6):
        r = subprocess.run(["curl", "-sSfL", "--retry", "5", "--retry-all-errors"] + args, capture_output=True)
        if r.returncode == 0:
            return r.stdout
        print("curl lỗi, thử lại:", r.stderr.decode()[-200:], file=sys.stderr)
    sys.exit("không tải được")


final = curl(["-o", "/dev/null", "-r", "0-0", "-w", "%{url_effective}", url]).decode()
head = curl(["-I", final]).decode().lower()
size = int([l for l in head.splitlines() if l.startswith("content-length")][-1].split(":")[1])


def rng(a, b):
    return curl(["-r", f"{a}-{b}", final])


tail = rng(max(0, size - 1_048_576), size - 1)
eocd = tail.rfind(b"PK\x05\x06")
cd_size, cd_off = struct.unpack("<II", tail[eocd + 12:eocd + 20])
cd = rng(cd_off, cd_off + cd_size - 1)
p = 0
while p < len(cd):
    (sig, _, _, _, method, _, _, _, csize, usize, nlen, elen, clen, _, _, _, loff) = struct.unpack("<IHHHHHHIIIHHHHHII", cd[p:p + 46])
    name = cd[p + 46:p + 46 + nlen].decode()
    if name == member:
        lh = rng(loff, loff + 29)
        lnlen, lelen = struct.unpack("<HH", lh[26:30])
        start = loff + 30 + lnlen + lelen
        data = rng(start, start + csize - 1)
        raw = zlib.decompress(data, -15) if method == 8 else data
        assert len(raw) == usize, (len(raw), usize)
        open(out, "wb").write(raw)
        print("ok", member, usize)
        sys.exit(0)
    p += 46 + nlen + elen + clen
sys.exit("không thấy " + member)
