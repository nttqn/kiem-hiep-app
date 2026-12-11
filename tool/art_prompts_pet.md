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

## Bậc 0 (6 con) — lưu thành `beast_<look>.png`

Chat ChatGPT mới, gửi kèm **2 ảnh** theo thứ tự: `art_in/ride_nau.png`
(mẫu nét vẽ sprite) rồi `art_in/pet_<look>.png`. Dán khung dưới, thay
`<GHI CHÚ>` theo bảng dưới khung.

```
The first attached image is a game sprite sheet of a horse; the second is an
illustration of a spirit-beast companion. Draw a 2D sprite sheet of THAT
beast (same colours, markings, fur, scales, horns, tails and ornaments as the
illustration) in the art style of the FIRST image: the same outline weight,
painted shading, colour saturation and level of detail, with cute game-
sprite proportions (a slightly big head). <GHI CHÚ>

No rider, no person, no saddle.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same size and
scale, strict SIDE VIEW with the head facing RIGHT in every figure, the feet
(or the lowest point) of every figure on the same ground line in each row.
Wide empty space between every figure; nothing touches or overlaps; no
shadows, no ground, no clouds, no smoke, no dust, no loose effects.
- Row 1 – idle: 4 frames of a calm idle (breathing, an ear or tail flick,
  the head dipping slightly).
- Row 2 – moving: a 4-frame <MOVE> cycle.
- Row 3 – attack: 4 frames of <ATTACK>, from wind-up to the strike and
  back.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

| look | `<GHI CHÚ>` | `<MOVE>` | `<ATTACK>` |
|---|---|---|---|
| tiger | A tiger cub, black with cream stripes. | running (bounding gallop, legs gathered then stretched) | a pounce with a claw swipe and open jaws |
| fox | A white fox with several flowing tails held up behind it. | running (light trot-gallop, tails streaming back) | a quick lunge and bite, tails flaring |
| kylin | A young qilin with flame-like mane and tail (flames are part of its body, kept close). | running (prancing gallop) | rearing up and stamping down with the head thrust forward |
| dragon | A small Chinese dragon floating in the air, body in an S-curve, NO legs touching the ground. | flying (body undulating like a wave, little legs tucked) | lunging forward with open jaws, body coiling then stretching |
| crane | A red-crowned crane standing on long thin legs. | walking with wings half open (one wing-beat over the 4 frames) | a fast beak strike forward with the wings spread |
| turtle | A turtle walking on all four legs, shell on top. | walking (slow, legs stepping) | a head strike forward from the shell, mouth open |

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
