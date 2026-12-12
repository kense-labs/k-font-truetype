import std;
import font_truetype from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    var k = 0;
    for off in 16 { for len in 10 { for mode in 2 {
        var data: u8[36] = [0; 36]; data[1] = 1; data[5] = 1;
        data[12] = 99; data[13] = 109; data[14] = 97; data[15] = 112;
        data[23] = (24 + off) as u8; data[27] = len as u8;
        var t = font_truetype::Table { offset: 12, size: 99 };
        let rc = font_truetype::read_table(data[..], if mode == 0 { "cmap" } else { "hhea" }, t);
        let want = mode == 0 && (off == 4 || off == 8 || off == 12) && off + len <= 12;
        law(k, want, rc == 0, if want { t.offset == 24 + off && t.size == len } else { t.offset == 12 && t.size == 99 }); k += 1;
    } } }
}
