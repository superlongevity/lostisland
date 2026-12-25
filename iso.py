import os, struct, time
B = 2048
b16 = lambda v: struct.pack("<H", v) + struct.pack(">H", v)
b32 = lambda v: struct.pack("<I", v) + struct.pack(">I", v)
def stamp():
    t = time.gmtime(); return bytes([t.tm_year - 1900, t.tm_mon, t.tm_mday, t.tm_hour, t.tm_min, t.tm_sec, 0])
class Node:
    def __init__(s, name, kind, data=b"", mode=0o644):
        s.name, s.kind, s.data, s.mode, s.kids, s.up, s.at, s.size = name, kind, data, mode, [], None, 0, len(data)
def tree(path, name=""):
    n = Node(name, "d", mode=0o755)
    for f in sorted(os.listdir(path)):
        p = os.path.join(path, f)
        if os.path.islink(p): k = Node(f, "l", os.readlink(p).encode(), 0o755)
        elif os.path.isdir(p): k = tree(p, f)
        else: k = Node(f, "f", open(p, "rb").read(), 0o755 if os.access(p, os.X_OK) else 0o644)
        k.up = n; n.kids.append(k)
    return n
def susp(n, name, now, first=False, ce=0):
    links = 2 + sum(k.kind == "d" for k in n.kids) if n.kind == "d" else 1
    o = b"SP\x07\x01\xbe\xef\x00" if first else b""
    o += b"PX\x24\x01" + b32({"d": 0o040000, "l": 0o120000, "f": 0o100000}[n.kind] | n.mode) + b32(links) + b32(0) + b32(0)
    o += b"TF\x1a\x01\x0e" + now * 3
    if name: o += b"NM" + bytes([5 + len(name.encode()), 1, 0]) + name.encode()
    if n.kind == "l" and name:
        parts = b"".join(b"\x08\x00" if not c else bytes([0, len(c)]) + c for c in n.data.split(b"/")); o += b"SL" + bytes([5 + len(parts), 1, 0]) + parts
    if first: o += b"CE\x1c\x01" + b32(ce) + b32(0) + b32(ERLEN)
    return o
A, D, S = b"RRIP_1991A", b"THE ROCK RIDGE INTERCHANGE PROTOCOL PROVIDES SUPPORT FOR POSIX FILE SYSTEM SEMANTICS", b"PLEASE CONTACT DISC PUBLISHER FOR SPECIFICATION SOURCE."
ER = b"ER" + bytes([8 + len(A) + len(D) + len(S), 1, len(A), len(D), len(S), 1]) + A + D + S; ERLEN = len(ER)
def record(n, ident, su, now):
    r = b"\x00" + b32(n.at) + b32(n.size if n.kind != "l" else 0) + now + bytes([2 if n.kind == "d" else 0, 0, 0]) + b16(1) + bytes([len(ident)]) + ident
    if len(ident) % 2 == 0: r += b"\x00"
    r += su
    if len(r) % 2 == 0: r += b"\x00"
    assert len(r) < 255; return bytes([len(r) + 1]) + r
def build(folder, out, volume):
    now = stamp(); root = tree(folder); root.up = root; dirs = [root]
    for d in dirs:
        for i, k in enumerate(d.kids): k.id = b"D%05d" % i if k.kind == "d" else b"F%05d.;1" % i
        d.kids.sort(key=lambda k: k.id); dirs += [k for k in d.kids if k.kind == "d"]
    def body(d, ce=0):
        o, sec = b"", 0
        for r in [record(d, b"\x00", susp(d, "", now, d is root, ce), now), record(d.up, b"\x01", susp(d.up, "", now), now)] + [record(k, k.id, susp(k, k.name, now), now) for k in d.kids]:
            if len(o) % B + len(r) > B: o += b"\x00" * (-len(o) % B)
            o += r
        return o + b"\x00" * (-len(o) % B)
    at = 20
    for d in dirs: d.at = at; d.size = len(body(d)); at += d.size // B
    ce = at; at += 1; files = []
    for d in dirs:
        for k in d.kids:
            if k.kind == "f": k.at = at; files.append(k); at += -(-len(k.data) // B)
            elif k.kind == "l": k.at = ce
    def table(e): return b"".join(bytes([1 if d is root else len(d.id), 0]) + struct.pack(e + "IH", d.at, dirs.index(d.up) + 1) + (b"\x00\x00" if d is root else d.id + b"\x00" * (len(d.id) % 2)) for d in dirs)
    pt = table("<"); date = time.strftime("%Y%m%d%H%M%S00", time.gmtime()).encode() + b"\x00"; none = b"0" * 16 + b"\x00"; assert len(pt) <= B
    v = b"\x01CD001\x01\x00" + b" " * 32 + volume.encode().ljust(32) + b"\x00" * 8 + b32(at) + b"\x00" * 32 + b16(1) + b16(1) + b16(B) + b32(len(pt)) + struct.pack("<II", 18, 0) + struct.pack(">II", 19, 0)
    v += record(root, b"\x00", b"", now) + b" " * 128 * 4 + b" " * 37 * 3 + date + date + none + date + b"\x01\x00"
    img = bytearray(at * B)
    def put(s, x): img[s * B:s * B + len(x)] = x
    put(16, v); put(17, b"\xffCD001\x01"); put(18, pt); put(19, table(">")); put(ce, ER)
    for d in dirs: put(d.at, body(d, ce))
    for k in files: put(k.at, k.data)
    open(out, "wb").write(img)
