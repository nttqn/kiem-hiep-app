# Thú cưỡi vẽ tay (nhánh `sprite-hero`)

Mỗi thú cưỡi là **một ảnh** `art_in/mount_<id>.png`: 2 hàng × 4 hình, nhìn
ngang, đầu quay sang **phải**, có **yên trống** trên lưng (không vẽ người:
game đặt nhân vật lên yên).

| Hàng | Động tác | Game dùng khi |
|---|---|---|
| 1 | Đứng (idle) | đứng yên, 4 hình/giây |
| 2 | Phi (run) | đang chạy, 4 hình = 1 nhịp phi |

Công cụ `tool/mount_sheet.js` tự tìm yên (chỗ lưng giữa hai chân trước và
sau) để đặt người ngồi, và tự đo độ nhún của từng hình phi để người nhún theo.
Thú chưa có ảnh vẫn dùng hình vẽ code như cũ. Phi Kiếm giữ hình code.

Ngoại hình thú (Ô Truy, Ngọc Long Câu…) là ảnh riêng `mount_<id ngoại hình>.png`.
Khi chưa có ảnh riêng, ngoại hình đó vẫn dùng hình code (không lấy ảnh thú
gốc, vì màu khác hẳn). Prompt ngoại hình ở cuối file.

Cách làm:

1. **Con đầu tiên (Ngựa Nâu):** chat ChatGPT mới, gửi kèm
   `art_in/hero_hoa_m.png` (để giữ nét vẽ và cỡ so với người), dán prompt.
2. **Các con sau:** gửi kèm **2 ảnh**: `art_in/hero_hoa_m.png` và
   `art_in/mount_nau.png` (đã đạt, để giữ bố cục và cỡ), dán prompt của con đó.
3. Lưu đúng tên vào `art_in/`, báo "rồi".

Ảnh hỏng thường gặp và câu sửa:
- Có người ngồi trên lưng → "no rider, only an empty saddle".
- Quay đầu sang trái → "strict side view, head facing right".
- Hình dính nhau → "leave wide empty space between every figure".

---

## Ngựa Nâu — lưu thành `mount_nau.png`

Gửi kèm `art_in/hero_hoa_m.png`.

```
The attached image is a sprite sheet of a game character. In the SAME art
style (same outline weight, painted shading, colour saturation and level of
detail), draw a 2D sprite sheet of his MOUNT: a sturdy brown pack horse,
chestnut-brown coat, dark brown mane and tail, with an EMPTY red leather
saddle and red saddle blanket on its back, simple bridle. Cute but not
babyish proportions (a slightly big head, sturdy legs), sized so the attached
character could ride it: the saddle about as high as his waist.

NO rider, no person, no weapon. Only the animal with its empty saddle.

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

## Các con sau

Gửi kèm **2 ảnh**: `art_in/hero_hoa_m.png` và `art_in/mount_nau.png`. Dán
khung dưới đây, thay dòng `<MÔ TẢ>` bằng mô tả của con đó, lưu đúng tên.

```
The first attached image is a sprite sheet of a game character; the second is
a sprite sheet of a horse he rides. In the SAME art style as both (same
outline weight, painted shading, colour saturation, level of detail) and the
SAME layout, scale and poses as the second sheet, draw the sprite sheet of a
different mount:

<MÔ TẢ>

It carries an EMPTY saddle on its back at about the same height as the
horse's saddle. NO rider, no person, no weapon.

LAYOUT: exactly 2 rows × 4 figures = 8 figures, all the same size and scale,
strict SIDE VIEW with the head facing RIGHT in every figure, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no dust, no effects.
- Row 1 – standing: 4 frames of a calm idle (breathing, the head and tail
  moving slightly), all feet on the ground.
- Row 2 – running: a 4-frame run cycle of this animal, as in the second sheet.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

| Lưu thành | `<MÔ TẢ>` |
|---|---|
| `mount_bachma.png` | A noble white warhorse, snow-white coat, light silver-grey mane and tail, an elegant arched neck; a deep blue saddle and blue saddle blanket with silver trim. |
| `mount_hanhuyet.png` | A legendary blood-sweating steed: slender and fast, glossy deep red-orange coat, dark crimson mane and tail; a golden saddle and gold-trimmed saddle blanket. |
| `mount_longma.png` | A dragon horse: a horse's body covered in teal-blue dragon scales, a flowing pale aqua mane and tail like water, small dragon whiskers and two short horns, cloud-like fur at the fetlocks; a golden saddle. |
| `mount_bachho.png` | A big white tiger, white fur with bold black stripes, powerful build, walking on four paws; a blue saddle with a blue saddle blanket. (Running: a bounding tiger run.) |
| `mount_hacbao.png` | A sleek black panther of the southern jungle, dark charcoal fur with faint darker rosettes, glowing green eyes, long tail; a moss-green saddle. (Running: a low bounding panther run.) |
| `mount_thanloc.png` | A sacred deer of the immortal mountains: tawny fawn coat with cream spots and a cream chest, large branching antlers with a faint jade glow; a jade-green saddle. (Running: graceful bounding leaps.) |
| `mount_cuusac.png` | The Nine-Coloured Divine Deer: pearl-white coat with a soft lavender sheen, a flowing lavender mane, tall antlers shimmering in rainbow hues; a golden saddle. (Running: graceful bounding leaps.) |
| `mount_kylan.png` | A fire qilin (Chinese unicorn): a horse-like body covered in red scales, a deer-like head with one curved horn, a golden-orange flaming mane and tail, cloven hooves; a teal saddle. Flames are painted as part of the mane, no separate fire effects. |
| `mount_huyenminh.png` | A dark netherworld qilin: a horse-like body with near-black deep purple scales, one curved horn, a violet flaming mane and tail, glowing crimson eyes, cloven hooves; a crimson saddle. Flames are part of the mane, no separate effects. |
| `mount_bachda.png` | A white Bactrian camel of the western desert caravans: cream-white shaggy coat, sandy-tan neck fur, two humps; a red saddle with tassels fitted between the two humps. (Running: a camel's loping run.) |
| `mount_tienhac.png` | A giant immortal crane of Kunlun, big enough to ride: white body, black neck and black wing tips, a red crown, long thin legs; a cyan saddle on its back between the wings, wings folded. (Row 2: running on its long legs with the wings half spread, NOT flying high: the feet stay near the ground line.) |

---

## Ngoại hình thú cưỡi

Làm sau, khi thú gốc đã đạt. Gửi kèm **2 ảnh**: `art_in/hero_hoa_m.png` và
**ảnh thú gốc** `art_in/mount_<thú gốc>.png`, dán:

```
The first attached image is a sprite sheet of a game character; the second is
the sprite sheet of his mount. Redraw the SECOND sheet exactly (same animal,
same 8 poses, same layout, scale, outline and art style), changing only its
colours:

<MÀU MỚI>

Fully transparent background, no rider, no text, no grid lines.
```

| Lưu thành | Thú gốc | `<MÀU MỚI>` |
|---|---|---|
| `mount_nau_o.png` | nau | Ô Truy: jet-black coat, black mane and tail, a golden saddle. |
| `mount_nau_tuyet.png` | nau | Tuyết Câu (winter festival): snow-white coat, red mane and tail, a golden saddle hung with little red lanterns. |
| `mount_bachma_ngoc.png` | bachma | Ngọc Long Câu: pale jade-green coat, mint-green mane and tail, a dark green saddle. |
| `mount_hanhuyet_kim.png` | hanhuyet | Kim Diệm Bảo Mã: shining golden coat, flame-orange mane and tail, a dark red saddle. |
| `mount_bachho_bang.png` | bachho | Băng Phách Hổ: icy pale-blue fur with deep blue stripes, a bright cyan saddle. |
| `mount_bachho_hac.png` | bachho | Hắc Sát Hổ: charcoal-black fur with golden stripes, a red saddle. |
| `mount_thanloc_anh.png` | thanloc | Anh Đào Lộc: cherry-blossom pink coat with white spots, a deep pink saddle. |
| `mount_thanloc_tuyet.png` | thanloc | Tuyết Lộc (winter festival): snow-white coat, red antler ribbons, a golden saddle. |
| `mount_kylan_lam.png` | kylan | Lam Diệm Kỳ Lân: royal blue scales, pale ice-blue flaming mane and tail, a golden saddle. |
| `mount_huyenminh_huyet.png` | huyenminh | Huyết Ngục Kỳ Lân: blood-dark maroon scales, bright red flaming mane and tail, a golden saddle. |
| `mount_longma_kim.png` | longma | Kim Lân Long Mã: golden scales, pale cream-gold mane and tail, a teal saddle. |
| `mount_cuusac_nguyet.png` | cuusac | Nguyệt Quang Lộc: moonlight pale blue-silver coat, white mane, a periwinkle-blue saddle. |
