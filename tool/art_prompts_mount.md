# Thú cưỡi vẽ tay (nhánh `sprite-hero`)

Mỗi thú cưỡi là **một ảnh** `art_in/ride_<id>.png`: 2 hàng × 4 hình, nhìn
ngang, đầu quay sang **phải**, có **yên trống** trên lưng (không vẽ người:
game đặt nhân vật lên yên).

> Tên là `ride_…`, **không phải** `mount_…`: `art_in/mount_<id>.png` là tranh
> minh họa của màn Thú cưỡi, đừng ghi đè. Tranh đó được gửi kèm làm mẫu thiết
> kế, để sprite giống đúng con thú trong game.

| Hàng | Động tác | Game dùng khi |
|---|---|---|
| 1 | Đứng (idle) | đứng yên, 4 hình/giây |
| 2 | Phi (run) | đang chạy, 4 hình = 1 nhịp phi |

Công cụ `tool/mount_sheet.js` tự tìm yên (chỗ lưng giữa hai chân trước và
sau) để đặt người ngồi, và tự đo độ nhún của từng hình phi để người nhún theo.
Thú chưa có ảnh vẫn dùng hình vẽ code như cũ. Phi Kiếm giữ hình code.

Ngoại hình thú (Ô Truy, Ngọc Long Câu…) là ảnh riêng `ride_<id ngoại hình>.png`.
Khi chưa có ảnh riêng, ngoại hình đó vẫn dùng hình code (không lấy ảnh thú
gốc, vì màu khác hẳn).

Ảnh hỏng thường gặp và câu sửa:
- Có người ngồi trên lưng → "no rider, only an empty saddle".
- Quay đầu sang trái → "strict side view, head facing right".
- Hình dính nhau → "leave wide empty space between every figure".
- Vẽ kiểu tả thực như tranh minh họa → "in the chibi sprite style of the
  FIRST image, not the realistic style of the second".

---

## Ngựa Nâu (con đầu tiên) — lưu thành `ride_nau.png`

Chat ChatGPT mới, gửi kèm **2 ảnh**: `art_in/hero_hoa_m.png` rồi
`art_in/mount_nau.png`.

```
The first attached image is a sprite sheet of a game character. The second
is a realistic illustration of his horse. Draw a 2D sprite sheet of THAT
horse (same coat colour, mane, saddle, saddle blanket, bridle, tassels and
gear as the illustration) in the art style of the FIRST image: the same
outline weight, painted shading, colour saturation and level of detail, with
cute but not babyish game-sprite proportions (a slightly big head, sturdy
legs). Size it so the character in the first image could ride it: the
saddle about as high as his waist.

NO rider, no person, no weapon. Only the animal with its EMPTY saddle.

LAYOUT: exactly 2 rows × 4 figures = 8 figures, all the same size and scale,
strict SIDE VIEW with the head facing RIGHT in every figure, hooves on the
same ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no dust, no effects.
- Row 1 – standing: 4 frames of a calm idle (breathing, an ear flick, the
  tail swaying, the head dipping slightly), all four hooves on the ground.
- Row 2 – galloping: a 4-frame gallop cycle (legs gathered under the body,
  front legs reaching forward, fully stretched, back legs pushing off), mane
  and tail flowing back.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

## Các thú gốc còn lại

Chat mới, gửi kèm **3 ảnh** theo thứ tự: `art_in/hero_hoa_m.png`,
`art_in/ride_nau.png` (đã đạt), `art_in/mount_<id>.png` (tranh của con đó).
Dán khung dưới, thay `<GHI CHÚ>` theo bảng, lưu thành `ride_<id>.png`.

```
The first attached image is a sprite sheet of a game character; the second
is the sprite sheet of a horse he rides; the third is a realistic
illustration of another mount. Draw the sprite sheet of the mount in the
THIRD image (same colours, markings, horns or antlers, saddle and gear as
the illustration) in the art style, scale and layout of the FIRST and SECOND
sheets: same outline weight, painted shading and game-sprite proportions,
its saddle at about the same height as the horse's. <GHI CHÚ>

NO rider, no person, no weapon. Only the animal with its EMPTY saddle.

LAYOUT: exactly 2 rows × 4 figures = 8 figures, all the same size and scale,
strict SIDE VIEW with the head facing RIGHT in every figure, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no dust, no effects.
- Row 1 – standing: 4 frames of a calm idle (breathing, the head and tail
  moving slightly), all feet on the ground.
- Row 2 – running: a 4-frame run cycle of this animal.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

| Lưu thành | Tranh gửi kèm | `<GHI CHÚ>` |
|---|---|---|
| `ride_bachma.png` | `mount_bachma.png` | A white warhorse. Row 2: a gallop like the second sheet. |
| `ride_hanhuyet.png` | `mount_hanhuyet.png` | A slender, fast steed. Row 2: a gallop like the second sheet. |
| `ride_longma.png` | `mount_longma.png` | A scaled dragon horse. Row 2: a gallop like the second sheet. |
| `ride_bachho.png` | `mount_bachho.png` | A big white tiger on four paws. Row 2: a bounding tiger run. |
| `ride_hacbao.png` | `mount_hacbao.png` | A sleek black panther. Row 2: a low bounding panther run. |
| `ride_thanloc.png` | `mount_thanloc.png` | A sacred deer. Row 2: graceful bounding leaps, feet near the ground line. |
| `ride_cuusac.png` | `mount_cuusac.png` | The Nine-Coloured Divine Deer. Row 2: graceful bounding leaps, feet near the ground line. |
| `ride_kylan.png` | `mount_kylan.png` | A fire qilin; its flames are painted as part of the mane and tail, no separate fire effects. Row 2: a gallop. |
| `ride_huyenminh.png` | `mount_huyenminh.png` | A dark netherworld qilin; its flames are part of the mane and tail, no separate effects. Row 2: a gallop. |
| `ride_bachda.png` | `mount_bachda.png` | A two-humped camel, the saddle between the humps. Row 2: a camel's loping run. |
| `ride_tienhac.png` | `mount_tienhac.png` | A giant crane, the saddle on its back between the folded wings. Row 2: running on its long legs with the wings half spread, NOT flying: the feet stay near the ground line. |

---

## Ngoại hình thú cưỡi

Làm sau, khi thú gốc đã đạt. Chat mới, gửi kèm **2 ảnh**: **sprite thú gốc**
`art_in/ride_<thú gốc>.png` rồi **tranh ngoại hình** `art_in/mount_<id ngoại hình>.png`.

```
The first attached image is the sprite sheet of a mount; the second is an
illustration of the same mount in different colours and gear. Redraw the
FIRST sheet exactly (same animal, same 8 poses, same layout, scale, outline
and sprite art style), changing only its colours, markings, saddle and gear
to match the SECOND image. Keep the sprite style of the first sheet, not
the realistic style of the second.

NO rider, no person. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

| Lưu thành | Sprite gốc | Tranh gửi kèm |
|---|---|---|
| `ride_nau_o.png` | `ride_nau.png` | `mount_nau_o.png` |
| `ride_nau_tuyet.png` | `ride_nau.png` | `mount_nau_tuyet.png` |
| `ride_bachma_ngoc.png` | `ride_bachma.png` | `mount_bachma_ngoc.png` |
| `ride_hanhuyet_kim.png` | `ride_hanhuyet.png` | `mount_hanhuyet_kim.png` |
| `ride_bachho_bang.png` | `ride_bachho.png` | `mount_bachho_bang.png` |
| `ride_bachho_hac.png` | `ride_bachho.png` | `mount_bachho_hac.png` |
| `ride_thanloc_anh.png` | `ride_thanloc.png` | `mount_thanloc_anh.png` |
| `ride_thanloc_tuyet.png` | `ride_thanloc.png` | `mount_thanloc_tuyet.png` (nếu chưa có trong `art_in/`, dùng `assets/art/mount_thanloc_tuyet.webp`) |
| `ride_kylan_lam.png` | `ride_kylan.png` | `mount_kylan_lam.png` |
| `ride_huyenminh_huyet.png` | `ride_huyenminh.png` | `mount_huyenminh_huyet.png` |
| `ride_longma_kim.png` | `ride_longma.png` | `mount_longma_kim.png` |
| `ride_cuusac_nguyet.png` | `ride_cuusac.png` | `mount_cuusac_nguyet.png` |
