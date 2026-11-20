"""Pull the VFX Studio texture library (a JSON table inside the plugin's .rbxm) out to textures.json.
Usage: python rbxm_dump.py <Plugin.rbxm> <out.json>"""
import json
import struct
import sys


def lz4_block(src, size):
    dst = bytearray()
    i, n = 0, len(src)
    while i < n:
        token = src[i]
        i += 1
        lit = token >> 4
        if lit == 15:
            while True:
                b = src[i]
                i += 1
                lit += b
                if b != 255:
                    break
        dst += src[i:i + lit]
        i += lit
        if i >= n:
            break
        off = src[i] | (src[i + 1] << 8)
        i += 2
        ml = token & 15
        if ml == 15:
            while True:
                b = src[i]
                i += 1
                ml += b
                if b != 255:
                    break
        ml += 4
        start = len(dst) - off
        if off >= ml:
            dst += dst[start:start + ml]
        else:
            for k in range(ml):
                dst.append(dst[start + k])
    return bytes(dst)


def chunks(data):
    i = 32  # header
    while i < len(data):
        name = data[i:i + 4]
        clen, ulen = struct.unpack_from("<II", data, i + 4)
        i += 16
        if clen == 0:
            body = data[i:i + ulen]
            i += ulen
        else:
            raw = data[i:i + clen]
            i += clen
            if raw[:4] == b"\x28\xb5\x2f\xfd":
                raise SystemExit("zstd chunk: install zstandard")
            body = lz4_block(raw, ulen)
        yield name, body
        if name == b"END\x00":
            break


def strings(body):
    """String values of a PROP chunk (type 0x01)."""
    i = 4
    (nlen,) = struct.unpack_from("<I", body, i)
    i += 4 + nlen
    if body[i] != 0x01:
        return
    i += 1
    while i + 4 <= len(body):
        (slen,) = struct.unpack_from("<I", body, i)
        i += 4
        if slen > len(body) - i:
            return
        yield body[i:i + slen]
        i += slen


def main():
    # the table is split over StringValues Chunk1..ChunkN (the plugin's LocalVFXData joins them)
    data = open(sys.argv[1], "rb").read()
    names, values = {}, {}
    for name, body in chunks(data):
        if name != b"PROP":
            continue
        cls = struct.unpack_from("<I", body, 0)[0]
        nlen = struct.unpack_from("<I", body, 4)[0]
        prop = body[8:8 + nlen]
        if prop == b"Name":
            names[cls] = list(strings(body))
        elif prop == b"Value":
            values[cls] = list(strings(body))
    pieces = []
    for cls, vals in values.items():
        for i, v in enumerate(vals):
            label = names.get(cls, [])[i] if i < len(names.get(cls, [])) else b""
            if label.startswith(b"Chunk") and b"Keywords" in v:
                pieces.append((int(label[5:]), v))
    pieces.sort()
    text = b"".join(v for _, v in pieces).decode("utf-8", "replace")
    table = json.loads(text)
    json.dump(table, open(sys.argv[2], "w", encoding="utf-8"))
    print(len(table), "entries")


main()
