"""Klase u dex fajlovima AAB/APK-a po paketu (gruba procjena bajtova: class_data + kod po klasi).
python -I dex_pkgs.py <paket> [dubina]"""
import collections
import io
import struct
import sys
import zipfile

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")
path = sys.argv[1]
depth = int(sys.argv[2]) if len(sys.argv) > 2 else 2
z = zipfile.ZipFile(path)


def uleb(b, o):
    r = 0
    s = 0
    while True:
        x = b[o]
        o += 1
        r |= (x & 0x7F) << s
        if x < 0x80:
            return r, o
        s += 7


counts = collections.Counter()
sizes = collections.Counter()
for name in z.namelist():
    if not name.endswith(".dex"):
        continue
    d = z.read(name)
    (string_ids_size, string_ids_off, type_ids_size, type_ids_off) = struct.unpack_from("<IIII", d, 0x38)
    class_defs_size, class_defs_off = struct.unpack_from("<II", d, 0x60)

    def string(i):
        off = struct.unpack_from("<I", d, string_ids_off + 4 * i)[0]
        n, o = uleb(d, off)
        e = d.index(b"\0", o)
        return d[o:e].decode("utf-8", "replace")

    def type_name(t):
        return string(struct.unpack_from("<I", d, type_ids_off + 4 * t)[0])

    # kod: code_item insns_size po metodi (grubo: 2 B po instrukciji)
    for i in range(class_defs_size):
        base = class_defs_off + 32 * i
        cls, _, _, _, _, _, class_data_off, _ = struct.unpack_from("<IIIIIIII", d, base)
        tn = type_name(cls)[1:-1]
        parts = tn.split("/")
        key = ".".join(parts[:depth]) if len(parts) > depth else ".".join(parts[:-1]) or "(root)"
        counts[key] += 1
        nbytes = 32
        if class_data_off:
            o = class_data_off
            sf, o = uleb(d, o)
            inf, o = uleb(d, o)
            dm, o = uleb(d, o)
            vm, o = uleb(d, o)
            for _ in range(sf + inf):
                _, o = uleb(d, o)
                _, o = uleb(d, o)
            for _ in range(dm + vm):
                _, o = uleb(d, o)
                _, o = uleb(d, o)
                code_off, o = uleb(d, o)
                if code_off:
                    insns = struct.unpack_from("<I", d, code_off + 12)[0]
                    nbytes += 16 + 2 * insns
        sizes[key] += nbytes

tot = sum(sizes.values())
print(f"klasa {sum(counts.values())}, kod ~{tot/1e6:.2f} MB")
for k, v in sizes.most_common(30):
    print(f"{v/1e6:6.2f} MB {100*v/tot:5.1f}% {counts[k]:6d}  {k}")
