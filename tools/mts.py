import struct, zlib

def parse_mts(path):
    d = open(path, "rb").read()
    assert struct.unpack_from(">I", d, 0)[0] == 0x4D54534D
    sx, sy, sz = struct.unpack_from(">HHH", d, 6)
    i = 12 + sy
    nc = struct.unpack_from(">H", d, i)[0]; i += 2
    names = []
    for _ in range(nc):
        n = struct.unpack_from(">H", d, i)[0]; i += 2
        names.append(d[i:i+n].decode()); i += n
    raw = zlib.decompress(d[i:])
    N = sx * sy * sz
    p0 = [struct.unpack_from(">H", raw, k * 2)[0] for k in range(N)]
    p1 = raw[2 * N:3 * N]
    p2 = raw[3 * N:4 * N]
    grid, k = {}, 0
    for z in range(sz):
        for y in range(sy):
            for x in range(sx):
                grid[(x, y, z)] = (names[p0[k]], p1[k] & 0x7F, p2[k])
                k += 1
    return {"size": (sx, sy, sz), "grid": grid}
