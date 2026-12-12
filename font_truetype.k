namespace font_truetype;
import std;
struct Table { offset: i64 = 0, size: i64 = 0, }
struct Glyph { id: i64 = 0, advance: i64 = 0, baseline: i64 = 0, height: i64 = 0, missing: bool = false, }
fn truetype_diagnostic(rc: i64) -> const u8[:] {
    let messages = ["ok", "invalid font", "missing table", "invalid range", "invalid character", "invalid mapping"];
    if rc < 0 || rc >= messages.len { return "unknown"; } return messages[rc];
}
fn be(data: const u8[:], at: i64, n: i64) -> i64 {
    if n < 1 || n > 4 || at < 0 || at > data.len - n { return -1; }
    var v: i64 = 0; for j in n { v = 256 * v + data[at + j]; } return v;
}
fn signed16(v: i64) -> i64 { return if v >= 32768 { v - 65536 } else { v }; }
fn read_table(data: const u8[:], tag: const u8[:], out: Table&) -> i64 {
    let n = be(data, 4, 2);
    if tag.len != 4 || be(data, 0, 4) != 65536 || n < 1 || data.len < 12 + 16 * n { return 1; }
    for i in n { let p = 12 + 16 * i;
        if data[p..p + 4] != tag { continue; }
        let off = be(data, p + 8, 4); let len = be(data, p + 12, 4);
        if off < 12 + 16 * n || off % 4 != 0 || len > data.len - off { return 3; }
        out = Table { offset: off, size: len }; return 0;
    }
    return 2;
}
fn map12(t: const u8[:], cp: i64) -> i64 {
    let size = be(t, 4, 4); let n = be(t, 12, 4);
    if n < 0 || size > t.len || size < 16 + n * 12 { return -1; }
    var lo = 0; var hi = n;
    while lo < hi {
        let mid = (lo + hi) / 2; let p = 16 + mid * 12;
        let first = be(t, p, 4); let last = be(t, p + 4, 4);
        if first > last { return -1; }
        if cp < first { hi = mid; } else if cp > last { lo = mid + 1; } else { return be(t, p + 8, 4) + cp - first; }
    }
    return 0;
}
fn map4(t: const u8[:], cp: i64) -> i64 {
    let size = be(t, 2, 2); let twice = be(t, 6, 2);
    if twice < 2 || twice % 2 != 0 || size > t.len || size < 16 + 4 * twice { return -1; }
    if cp > 65535 { return 0; }
    for i in twice / 2 {
        let end = be(t, 14 + 2 * i, 2);
        if cp > end { continue; }
        let start = be(t, 16 + twice + 2 * i, 2); if cp < start { return 0; }
        let delta = be(t, 16 + 2 * twice + 2 * i, 2);
        let ptr = 16 + 3 * twice + 2 * i; let off = be(t, ptr, 2);
        if off == 0 { return (cp + delta) % 65536; }
        let idx = ptr + off + 2 * (cp - start);
        if idx + 2 > size || idx < 16 + 4 * twice || idx % 2 != 0 { return -1; }
        let value = be(t, idx, 2); if value == 0 { return 0; } return (value + delta) % 65536;
    }
    return 0;
}
fn lookup(cmap: const u8[:], cp: i64) -> i64 {
    let count = be(cmap, 2, 2); if count <= 0 || cmap.len < 4 + 8 * count || be(cmap, 0, 2) != 0 { return -1; }
    var fallback = -1;
    for i in count {
        let p = 4 + 8 * i; let platform = be(cmap, p, 2); let encoding = be(cmap, p + 2, 2);
        if platform != 0 && !(platform == 3 && (encoding == 1 || encoding == 10)) { continue; }
        let at = be(cmap, p + 4, 4); let fmt = be(cmap, at, 2);
        if fmt == 12 { return map12(cmap[at..], cp); }
        if fmt == 4 { fallback = at; }
    }
    if fallback < 0 { return -1; } return map4(cmap[fallback..], cp);
}
fn glyph(data: const u8[:], cp: i64, out: Glyph&) -> i64 {
    if cp < 0 || cp > 1114111 || (cp >= 55296 && cp <= 57343) { return 4; }
    var tables: Table[4] = [Table { .. }; 4]; let tags = ["cmap", "maxp", "hhea", "hmtx"];
    for i in 4 { let rc = read_table(data, tags[i], tables[i]); if rc != 0 { return rc; } }
    let t = tables[0]; let id = lookup(data[t.offset..t.offset + t.size], cp);
    if tables[1].size < 6 || tables[2].size < 36 { return 3; }
    let count = be(data, tables[1].offset + 4, 2);
    let base = tables[2].offset; let metrics = be(data, base + 34, 2);
    if id < 0 || id >= count || metrics < 1 || metrics > count { return 5; }
    if tables[3].size < metrics * 4 + 2 * (count - metrics) { return 3; }
    let advance = be(data, tables[3].offset + min(id, metrics - 1) * 4, 2);
    let ascent = signed16(be(data, base + 4, 2)); let descent = signed16(be(data, base + 6, 2)); let gap = signed16(be(data, base + 8, 2));
    out = Glyph { id: id, advance: advance, baseline: ascent, height: ascent - descent + gap, missing: id == 0 }; return 0;
}
fn break_before(used: i64, width: i64, g: Glyph) -> bool {
    return used > 0 && g.advance > 0 && (used > width || g.advance > width - used);
}
