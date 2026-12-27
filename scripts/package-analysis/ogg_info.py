"""Ogg Vorbis: kanali, sample rate, nominalni bitrate, trajanje, stvarni kbps. python -I ogg_info.py f1.ogg ..."""
import os
import struct
import sys


def info(path):
    data = open(path, "rb").read()
    # identifikacijski header: paket "\x01vorbis"
    i = data.find(b"\x01vorbis")
    ch = data[i + 11]
    rate = struct.unpack_from("<I", data, i + 12)[0]
    br_max, br_nom, br_min = struct.unpack_from("<iii", data, i + 16)
    # zadnja Ogg stranica: granule position = broj uzoraka
    j = data.rfind(b"OggS")
    gran = struct.unpack_from("<q", data, j + 6)[0]
    dur = gran / rate if rate else 0
    size = os.path.getsize(path)
    kbps = size * 8 / dur / 1000 if dur else 0
    vendor_i = data.find(b"\x03vorbis")
    vlen = struct.unpack_from("<I", data, vendor_i + 7)[0]
    vendor = data[vendor_i + 11: vendor_i + 11 + vlen].decode("utf-8", "replace")
    return ch, rate, br_nom, dur, size, kbps, vendor


tot = 0
tdur = 0
for p in sys.argv[1:]:
    ch, rate, nom, dur, size, kbps, vendor = info(p)
    tot += size
    tdur += dur
    print(f"{os.path.basename(p):28} ch={ch} {rate} Hz nom={nom/1000:.0f} kbps dur={dur:6.1f}s size={size/1e3:6.0f} KB real={kbps:5.1f} kbps  [{vendor}]")
print(f"ukupno {tot/1e6:.2f} MB, {tdur/60:.1f} min, prosjek {tot*8/tdur/1000:.1f} kbps")
