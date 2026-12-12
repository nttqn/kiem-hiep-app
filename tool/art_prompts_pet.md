# Linh thú vẽ tay

Mỗi linh thú, mỗi bậc tiến hóa là **một ảnh** `art_in/beast_<look>.png`
(bậc 0), `beast_<look>_1.png`, `beast_<look>_2.png`: 3 hàng × 4 hình, nhìn
ngang, đầu quay sang **phải**.

> Tên là `beast_…`, **không phải** `pet_…`: `art_in/pet_<look>[_n].png` là
> tranh minh họa của màn Linh thú, đừng ghi đè. Tranh đó được gửi kèm làm mẫu
> thiết kế.

| Hàng | Động tác | Game dùng khi |
|---|---|---|
| 1 | Đứng (idle) | đứng yên, 4 hình/giây |
| 2 | Chạy / bay | đang theo chủ, 4 hình = 1 nhịp |
| 3 | Tấn công | lúc cắn, vồ, mổ, phun (khoảng 1/3 giây) |

`tool/pet_sheet.js` cắt ảnh, đặt chân lên một đường nền, canh giữa thân. Linh
thú chưa có ảnh vẫn dùng hình vẽ code. Vầng sáng và đốm sáng của bậc tiến hóa
vẫn do game vẽ thêm, nên ảnh **không** cần mây, khói, hào quang.

| look | Tên (bậc 0 / 1 / 2) | Tranh mẫu |
|---|---|---|
| tiger | Hắc Hổ / Hắc Vân Hổ / U Minh Hổ Vương | `pet_tiger[_1/_2].png` |
| fox | Tuyết Hồ / Tam Vĩ / Cửu Vĩ Tuyết Hồ | `pet_fox…` |
| kylin | Kỳ Lân Con / Xích Diễm / Thánh Hỏa Kỳ Lân | `pet_kylin…` |
| dragon | Tiểu Bạch Long / Ngân Long / Cửu Thiên Thần Long | `pet_dragon…` |
| crane | Bạch Hạc / Vân Hạc / Cửu Tiêu Vân Hạc | `pet_crane…` |
| turtle | Huyền Quy / Huyền Giáp Quy / Huyền Vũ Thần Quy | `pet_turtle…` |

Ảnh hỏng thường gặp và câu sửa:
- Quay đầu sang trái → "strict side view, head facing right".
- Hình dính nhau → "leave wide empty space between every figure".
- Có mây, khói, lửa bay rời dưới chân → "no clouds, no smoke, no loose
  effects; only the animal".
- Thiếu/thừa hình → "exactly 3 rows of 4 figures, 12 in all".

---

## Bậc 0 (6 con)

Mỗi con một chat ChatGPT mới, gửi kèm **2 ảnh** đúng thứ tự ghi ở từng mục
(ảnh 1 lấy nét vẽ, ảnh 2 lấy thiết kế), rồi dán nguyên khung.

### 1. Hắc Hổ — lưu thành `beast_tiger.png`

Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/pet_tiger.png`

```
The first attached image is a game sprite sheet of a horse; the second is an
illustration of a black tiger cub, a small companion spirit beast. Draw a 2D
sprite sheet of THE BEAST IN THE SECOND IMAGE, keeping its design exactly
(black fur with the same stripes, cream muzzle, belly and paws, pale tail tip), in the art style of the FIRST image: the same outline weight,
painted shading, colour saturation and level of detail, with cute
game-sprite proportions (a slightly big head). Use the first image only for
its style: do not draw the horse.

No rider, no person, no saddle, no other animal.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all of the same beast at
the same size and scale, strict SIDE VIEW with the head facing RIGHT in
every figure; all feet of the standing figures on the same ground line in each row.
Wide empty space between every figure and between the rows; nothing touches
or overlaps.
- Row 1 – idle, 4 frames: standing on all four paws: breathing, an ear flick, the tail swaying, the head dipping slightly.
- Row 2 – moving, 4 frames: running: a 4-frame bounding gallop (legs gathered under the body, front legs reaching, fully stretched, back legs pushing off).
- Row 3 – attack, 4 frames: a pounce: crouching back, springing forward, a claw swipe with open jaws, landing.

No shadows, no ground, no clouds, no smoke, no dust, no motion lines, no
loose effects. Fully transparent background (no white haze or glow around
the figures), no text, no letters, no numbers, no frame borders, no grid
lines.
```

### 2. Tuyết Hồ — lưu thành `beast_fox.png`

Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/pet_fox.png`

```
The first attached image is a game sprite sheet of a horse; the second is an
illustration of a white snow fox, a small companion spirit beast. Draw a 2D
sprite sheet of THE BEAST IN THE SECOND IMAGE, keeping its design exactly
(white fur, blue-tipped fluffy tails and blue markings, with exactly the same number of tails in every figure), in the art style of the FIRST image: the same outline weight,
painted shading, colour saturation and level of detail, with cute
game-sprite proportions (a slightly big head). Use the first image only for
its style: do not draw the horse.

No rider, no person, no saddle, no other animal.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all of the same beast at
the same size and scale, strict SIDE VIEW with the head facing RIGHT in
every figure; all feet of the standing figures on the same ground line in each row.
Wide empty space between every figure and between the rows; nothing touches
or overlaps.
- Row 1 – idle, 4 frames: standing on all four paws: breathing, an ear flick, the tails swaying gently, the head dipping slightly.
- Row 2 – moving, 4 frames: running: a 4-frame light gallop (legs gathered, front legs reaching, fully stretched, back legs pushing off), the tails streaming back.
- Row 3 – attack, 4 frames: a quick bite: crouching back, lunging forward, biting with the tails flared, drawing back.

No shadows, no ground, no clouds, no smoke, no dust, no motion lines, no
loose effects. Fully transparent background (no white haze or glow around
the figures), no text, no letters, no numbers, no frame borders, no grid
lines.
```

### 3. Kỳ Lân Con — lưu thành `beast_kylin.png`

Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/pet_kylin.png`

```
The first attached image is a game sprite sheet of a horse; the second is an
illustration of a young qilin, a small companion spirit beast. Draw a 2D
sprite sheet of THE BEAST IN THE SECOND IMAGE, keeping its design exactly
(red and gold scales, horn, hooves, flame-shaped mane and tail; the flames are part of its body and stay attached to it), in the art style of the FIRST image: the same outline weight,
painted shading, colour saturation and level of detail, with cute
game-sprite proportions (a slightly big head). Use the first image only for
its style: do not draw the horse.

No rider, no person, no saddle, no other animal.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all of the same beast at
the same size and scale, strict SIDE VIEW with the head facing RIGHT in
every figure; all feet of the standing figures on the same ground line in each row.
Wide empty space between every figure and between the rows; nothing touches
or overlaps.
- Row 1 – idle, 4 frames: standing on all four hooves: breathing, the mane and tail flickering, the head dipping slightly.
- Row 2 – moving, 4 frames: running: a 4-frame prancing gallop (legs gathered, front legs reaching, fully stretched, back legs pushing off), mane and tail flowing back.
- Row 3 – attack, 4 frames: a stamp: rearing up on the hind legs, front hooves high, stamping down with the head thrust forward, recovering.

No shadows, no ground, no clouds, no smoke, no dust, no motion lines, no
loose effects. Fully transparent background (no white haze or glow around
the figures), no text, no letters, no numbers, no frame borders, no grid
lines.
```

### 4. Tiểu Bạch Long — lưu thành `beast_dragon.png`

Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/pet_dragon.png`

```
The first attached image is a game sprite sheet of a horse; the second is an
illustration of a small white Chinese dragon, a small companion spirit beast. Draw a 2D
sprite sheet of THE BEAST IN THE SECOND IMAGE, keeping its design exactly
(white and pale blue scales, golden horns, whiskers, blue mane and tail tuft, four little legs), in the art style of the FIRST image: the same outline weight,
painted shading, colour saturation and level of detail, with cute
game-sprite proportions (a slightly big head). Use the first image only for
its style: do not draw the horse.

No rider, no person, no saddle, no other animal.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all of the same beast at
the same size and scale, strict SIDE VIEW with the head facing RIGHT in
every figure; the dragon FLOATS in the air in every figure, its legs tucked or hanging free, never standing; the lowest point of every figure on the same line in each row.
Wide empty space between every figure and between the rows; nothing touches
or overlaps.
- Row 1 – idle, 4 frames: hovering in place, the body in a gentle S-curve: the curve rippling slowly, whiskers and tail swaying.
- Row 2 – moving, 4 frames: flying forward: a 4-frame cycle, the long body undulating like a wave, legs tucked back, mane and tail streaming back.
- Row 3 – attack, 4 frames: a lunge: coiling back, shooting forward, jaws wide open with the body stretched out, coiling again. No fire or breath.

No shadows, no ground, no clouds, no smoke, no dust, no motion lines, no
loose effects. Fully transparent background (no white haze or glow around
the figures), no text, no letters, no numbers, no frame borders, no grid
lines.
```

### 5. Bạch Hạc — lưu thành `beast_crane.png`

Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/pet_crane.png`

```
The first attached image is a game sprite sheet of a horse; the second is an
illustration of a white red-crowned crane, a small companion spirit beast. Draw a 2D
sprite sheet of THE BEAST IN THE SECOND IMAGE, keeping its design exactly
(white feathers, black neck and wing feathers, red crown, long thin legs), in the art style of the FIRST image: the same outline weight,
painted shading, colour saturation and level of detail, with cute
game-sprite proportions (a slightly big head). Use the first image only for
its style: do not draw the horse.

No rider, no person, no saddle, no other animal.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all of the same beast at
the same size and scale, strict SIDE VIEW with the head facing RIGHT in
every figure; the feet of the standing figures on the same ground line in each row.
Wide empty space between every figure and between the rows; nothing touches
or overlaps.
- Row 1 – idle, 4 frames: standing on both long legs with the wings FOLDED: breathing, the neck bending slightly, the head turning a little down and up.
- Row 2 – moving, 4 frames: flying forward: one full wing-beat in 4 frames (wings up, halfway down, fully down, halfway up), neck stretched forward, legs trailing behind.
- Row 3 – attack, 4 frames: a beak strike: neck drawn back with the wings half raised, the neck shooting forward, the beak fully extended with the wings spread, drawing back.

No shadows, no ground, no clouds, no smoke, no dust, no motion lines, no
loose effects. Fully transparent background (no white haze or glow around
the figures), no text, no letters, no numbers, no frame borders, no grid
lines.
```

### 6. Huyền Quy — lưu thành `beast_turtle.png`

Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/pet_turtle.png`

```
The first attached image is a game sprite sheet of a horse; the second is an
illustration of a green spirit turtle, a small companion spirit beast. Draw a 2D
sprite sheet of THE BEAST IN THE SECOND IMAGE, keeping its design exactly
(green patterned shell with golden trim, cream belly and neck, stout clawed legs), in the art style of the FIRST image: the same outline weight,
painted shading, colour saturation and level of detail, with cute
game-sprite proportions (a slightly big head). Use the first image only for
its style: do not draw the horse.

No rider, no person, no saddle, no other animal.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all of the same beast at
the same size and scale, strict SIDE VIEW with the head facing RIGHT in
every figure; all feet of the standing figures on the same ground line in each row.
Wide empty space between every figure and between the rows; nothing touches
or overlaps.
- Row 1 – idle, 4 frames: standing on four stout legs: breathing, the head rising and dipping slowly, a blink.
- Row 2 – moving, 4 frames: walking: a 4-frame slow walk cycle, the legs stepping in diagonal pairs, the shell rocking slightly.
- Row 3 – attack, 4 frames: a head strike: the head drawn back toward the shell, the neck shooting forward, a bite with the mouth wide open, drawing back.

No shadows, no ground, no clouds, no smoke, no dust, no motion lines, no
loose effects. Fully transparent background (no white haze or glow around
the figures), no text, no letters, no numbers, no frame borders, no grid
lines.
```

---

## Bậc 1 và 2 (12 ảnh) — lưu thành `beast_<look>_1.png`, `beast_<look>_2.png`

Làm **sau khi** bậc 0 của con đó đã đạt. Chat mới, gửi kèm **2 ảnh**:
`art_in/beast_<look>.png` (bậc 0 đã đạt) rồi `art_in/pet_<look>_<n>.png`
(tranh bậc tiến hóa đó).

```
The first attached image is the sprite sheet of a spirit beast; the second
is an illustration of the same beast after it evolved. Redraw the WHOLE
sprite sheet of the first image as the evolved beast of the second image:
its colours, markings, armour, ornaments, extra tails, horns and glowing
patterns, a little bigger and more majestic. Keep EXACTLY the layout, poses,
side view (head facing RIGHT), frame order and art style of the first sheet:
3 rows × 4 figures (idle, moving, attack), wide empty space between figures.

Flames, wisps or mist that are part of its body stay close to the body; no
separate clouds, no smoke under the feet, no ground, no shadows, no loose
effects. Fully transparent background (no haze or glow around the figures),
no text, no frame borders, no grid lines.
```

Sau khi lưu ảnh, nhắn để mình cắt và đưa vào game.
