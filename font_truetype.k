namespace font_truetype;
import std;
struct Table { offset: i64 = 0, size: i64 = 0, }
struct Glyph { id: i64 = 0, advance: i64 = 0, baseline: i64 = 0, height: i64 = 0, missing: bool = false, }
inline fn truetype_diagnostic(rc: i64) -> const u8[:] {
    let messages = ["ok", "invalid font", "missing table", "invalid range", "invalid character", "invalid mapping"];
    if rc < 0 || rc >= messages.len { return "unknown"; } return messages[rc];
}
inline fn be2(data: const u8[:], at: i64) -> i64 {
    if at < 0 || at > data.len - 2 { return -1; }
    let w = data[at..at + 2];
    return ((w[0] as i64) << 8) | (w[1] as i64);
}
inline fn be4(data: const u8[:], at: i64) -> i64 {
    if at < 0 || at > data.len - 4 { return -1; }
    let w = data[at..at + 4];
    return ((w[0] as i64) << 24) | ((w[1] as i64) << 16) | ((w[2] as i64) << 8) | (w[3] as i64);
}
inline fn be(data: const u8[:], at: i64, n: i64) -> i64 {
    if n == 2 { return be2(data, at); }
    if n == 4 { return be4(data, at); } else { if n < 1 || n > 4 || at < 0 || at > data.len - n { return -1; } var v: i64 = 0; for j in n { v = (v << 8) | (data[at + j] as i64); } return v; }
}
inline fn signed16(v: i64) -> i64 { return if v >= 32768 { v - 65536 } else { v }; }
inline fn read_table(data: const u8[:], tag: const u8[:], out: Table&) -> i64 {
    let n = be2(data, 4);
    if tag.len != 4 || be4(data, 0) != 65536 || n < 1 || data.len < 12 + (n << 4) { return 1; }
    let want = ((tag[0] as i64) << 24) | ((tag[1] as i64) << 16) | ((tag[2] as i64) << 8) | (tag[3] as i64);
    let min_off = 12 + (n << 4);
    for i in n {
        let p = 12 + (i << 4);
        if be4(data, p) != want { continue; }
        let off = be4(data, p + 8); let len = be4(data, p + 12);
        if off < min_off || (off & 3) != 0 || len > data.len - off { return 3; }
        out = Table { offset: off, size: len }; return 0;
    }
    return 2;
}
inline fn map12(t: const u8[:], cp: i64) -> i64 {
    let size = be4(t, 4); let n = be4(t, 12);
    if n < 0 || size > t.len || size < 16 + n * 12 { return -1; }
    var lo = 0; var hi = n;
    while lo < hi {
        let mid = (lo + hi) >> 1; let p = 16 + mid * 12;
        let first = be4(t, p); let last = be4(t, p + 4);
        if first > last { return -1; }
        if cp < first { hi = mid; } else if cp > last { lo = mid + 1; } else { return be4(t, p + 8) + cp - first; }
    }
    return 0;
}
inline fn map4(t: const u8[:], cp: i64) -> i64 {
    let size = be2(t, 2); let twice = be2(t, 6);
    if twice < 2 || (twice & 1) != 0 || size > t.len || size < 16 + (twice << 2) { return -1; }
    if cp > 65535 { return 0; }
    let segs = twice >> 1;
    var lo = 0; var hi = segs;
    while lo < hi {
        let mid = (lo + hi) >> 1;
        if cp > be2(t, 14 + (mid << 1)) { lo = mid + 1; } else { hi = mid; }
    }
    if lo >= segs { return 0; }
    let off2 = lo << 1;
    let start = be2(t, 16 + twice + off2); if cp < start { return 0; }
    let delta = be2(t, 16 + (twice << 1) + off2);
    let ptr = 16 + 3 * twice + off2; let off = be2(t, ptr);
    if off == 0 { return (cp + delta) & 65535; }
    let idx = ptr + off + ((cp - start) << 1);
    if idx + 2 > size || idx < 16 + (twice << 2) || (idx & 1) != 0 { return -1; }
    let value = be2(t, idx); if value == 0 { return 0; } return (value + delta) & 65535;
}
inline fn lookup(cmap: const u8[:], cp: i64) -> i64 {
    let count = be2(cmap, 2); if count <= 0 || cmap.len < 4 + (count << 3) || be2(cmap, 0) != 0 { return -1; }
    var fallback = -1;
    for i in count {
        let p = 4 + (i << 3); let platform = be2(cmap, p); let encoding = be2(cmap, p + 2);
        if platform != 0 && !(platform == 3 && (encoding == 1 || encoding == 10)) { continue; }
        let at = be4(cmap, p + 4); if at < 0 || at > cmap.len { continue; }
        let fmt = be2(cmap, at);
        if fmt == 12 { return map12(cmap[at..], cp); }
        if fmt == 4 { fallback = at; }
    }
    if fallback < 0 { return -1; } return map4(cmap[fallback..], cp);
}
inline fn glyph(data: const u8[:], cp: i64, out: Glyph&) -> i64 {
    if cp < 0 || cp > 1114111 || (cp >= 55296 && cp <= 57343) { return 4; }
    let n = be2(data, 4);
    if be4(data, 0) != 65536 || n < 1 || data.len < 12 + (n << 4) { return 1; }
    let min_off = 12 + (n << 4);
    var tables: Table[4] = [Table { .. }; 4];
    var rcs:    i64[4]   = [2, 2, 2, 2];
    for i in n {
        let p = 12 + (i << 4);
        let tag = be4(data, p);
        var slot = -1;
        if tag == 0x636d6170 { slot = 0; }
        else if tag == 0x6d617870 { slot = 1; }
        else if tag == 0x68686561 { slot = 2; }
        else if tag == 0x686d7478 { slot = 3; }
        if slot >= 0 && rcs[slot & 3] == 2 {
            let off = be4(data, p + 8); let len = be4(data, p + 12);
            if off < min_off || (off & 3) != 0 || data.len - off < len { rcs[slot & 3] = 3; }
            else { tables[slot & 3] = Table { offset: off, size: len }; rcs[slot & 3] = 0; }
        }
    }
    for i in 4 { if rcs[i] != 0 { return rcs[i]; } }
    let t = tables[0]; if t.offset < 0 || t.size < 0 || t.offset + t.size > data.len { return 3; }
    let id = lookup(data[t.offset..t.offset + t.size], cp);
    if tables[1].size < 6 || tables[2].size < 36 { return 3; }
    let count = be2(data, tables[1].offset + 4);
    let base = tables[2].offset; let metrics = be2(data, base + 34);
    if id < 0 || id >= count || metrics < 1 || metrics > count { return 5; }
    if tables[3].size < (metrics << 2) + ((count - metrics) << 1) { return 3; }
    let advance = be2(data, tables[3].offset + (min(id, metrics - 1) << 2));
    let ascent = signed16(be2(data, base + 4)); let descent = signed16(be2(data, base + 6)); let gap = signed16(be2(data, base + 8));
    out = Glyph { id: id, advance: advance, baseline: ascent, height: ascent - descent + gap, missing: id == 0 }; return 0;
}
inline fn break_before(used: i64, width: i64, g: Glyph) -> bool {
    return used > 0 && g.advance > 0 && (used > width || g.advance > width - used);
}
