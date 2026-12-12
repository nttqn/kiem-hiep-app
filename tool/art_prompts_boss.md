# Boss vẽ tay

Mỗi boss là **một ảnh** `art_in/boss_<id>.png`: 3 hàng × 4 hình (đứng, di
chuyển, tấn công), nhìn ngang, quay sang **phải**. Boss chưa có ảnh vẫn dùng
hình vẽ code, nên làm con nào đưa vào game con đó.

> Tên phải có `boss_` ở đầu. `art_in/<id>.png` là tranh minh họa của boss,
> **đừng ghi đè**; tranh đó được gửi kèm làm mẫu thiết kế.

Cách làm: mỗi boss một chat ChatGPT mới, khổ ảnh **ngang**, gửi 2 ảnh đúng thứ
tự ghi ở từng mục (ảnh 1 lấy nét vẽ, ảnh 2 lấy thiết kế), dán nguyên khung.

Sáu Hung Thú vẽ từ boss gốc nên tự đổi theo: Cửu Anh (whiteDragon), Thao
Thiết (yetiKing), Cùng Kỳ (kylin), Hỗn Độn (abyssLord), Tương Liễu
(snakeKing), Đào Ngột (scorpionKing).

Ảnh hỏng thường gặp và câu sửa:
- Quay mặt sang trái hoặc nhìn thẳng → "strict side view facing right in all
  12 poses".
- Hình dính nhau (giáo, áo choàng, đuôi) → "make every figure smaller and
  leave wide empty space between them".
- Thiếu/thừa hình → "exactly 3 rows of 4 figures, 12 in all".
- Có lửa, khói, nước bay rời → "no loose effects, only the boss".
- Mỗi hình một kiểu áo → "the exact same outfit and colours in all 12 poses".

Cắt ảnh: `node tool/pet_sheet.js . <thư mục xem trước> boss_<id>`, xem thử:
`flutter test tool/boss_sprite_test.dart`.

---

## Boss dạng người (13 con)

### 1. Kim Thương Bá Vương — lưu thành `boss_gbSpear.png`

Boss Hoàng Kim (Kim). Gửi kèm: `art_in/hero_hoa_m.png`, rồi `art_in/gbSpear.png`

```
The first attached image is the sprite sheet of a player character in my
game; the second is an illustration of a BOSS of the same game:
a golden spear warlord. Draw a 2D sprite sheet of THE BOSS IN THE SECOND IMAGE,
keeping the design exactly (ornate gold armour over a pale gold robe, small gold crown on a black topknot, long dark red cape, short beard, a long golden spear with a red tassel).
If the illustration shows only the upper body, complete the legs and the
lower robe in the same style. Use the art style of the FIRST image: the same
dark outline, painted chibi shading, colour saturation and level of detail,
but a boss: about 3.5 heads tall, broader, imposing and menacing. Use the
first image only for its style: do not draw that character.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss, outfit,
size and scale, full body, strict SIDE VIEW FACING RIGHT in every pose,
all feet of the standing figures on the same ground line in each row. Wide empty
space between every figure and between the rows; nothing touches or overlaps,
weapons, hair and capes included.
- Row 1 – idle, 4 frames: standing proudly, the spear held low and level at his side, the cape swaying. In this row nothing the boss holds rises above the top of the head, and the eyes stay open.
- Row 2 – moving, a 4-frame cycle: running forward, body leaning, the spear trailing low behind.
- Row 3 – attack, 4 frames: a spear thrust: spear drawn back, stepping in, a full thrust forward with both arms extended, recovering.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 2. Thanh Đằng Lão Quái — lưu thành `boss_gbWood.png`

Boss Hoàng Kim (Mộc). Gửi kèm: `art_in/hero_hoa_m.png`, rồi `art_in/gbWood.png`

```
The first attached image is the sprite sheet of a player character in my
game; the second is an illustration of a BOSS of the same game:
an old forest hermit. Draw a 2D sprite sheet of THE BOSS IN THE SECOND IMAGE,
keeping the design exactly (long white hair and beard, green layered robe covered in leaves and vines, leafy green cape, a gnarled wooden staff with a glowing green orb).
If the illustration shows only the upper body, complete the legs and the
lower robe in the same style. Use the art style of the FIRST image: the same
dark outline, painted chibi shading, colour saturation and level of detail,
but a boss: about 3.5 heads tall, broader, imposing and menacing. Use the
first image only for its style: do not draw that character.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss, outfit,
size and scale, full body, strict SIDE VIEW FACING RIGHT in every pose,
all feet of the standing figures on the same ground line in each row. Wide empty
space between every figure and between the rows; nothing touches or overlaps,
weapons, hair and capes included.
- Row 1 – idle, 4 frames: standing hunched, leaning on the staff, beard and leaves swaying. In this row nothing the boss holds rises above the top of the head, and the eyes stay open.
- Row 2 – moving, a 4-frame cycle: striding forward quickly, the staff carried low.
- Row 3 – attack, 4 frames: a staff strike: staff raised back, swinging down, striking forward with the orb in front, recovering.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 3. Hàn Mai Tiên Tử — lưu thành `boss_gbLady.png`

Boss Hoàng Kim (Thủy). Gửi kèm: `art_in/hero_hoa_m.png`, rồi `art_in/gbLady.png`

```
The first attached image is the sprite sheet of a player character in my
game; the second is an illustration of a BOSS of the same game:
an elegant ice fairy swordswoman. Draw a 2D sprite sheet of THE BOSS IN THE SECOND IMAGE,
keeping the design exactly (long black hair with silver plum-blossom hairpins, white and ice-blue flowing robe with plum-blossom embroidery, white fur collar, long blue sashes, a pale ice-blue sword).
If the illustration shows only the upper body, complete the legs and the
lower robe in the same style. Use the art style of the FIRST image: the same
dark outline, painted chibi shading, colour saturation and level of detail,
but a boss: about 3.5 heads tall, broader, imposing and menacing. Use the
first image only for its style: do not draw that character.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss, outfit,
size and scale, full body, strict SIDE VIEW FACING RIGHT in every pose,
all feet of the standing figures on the same ground line in each row. Wide empty
space between every figure and between the rows; nothing touches or overlaps,
weapons, hair and capes included.
- Row 1 – idle, 4 frames: standing gracefully, the sword held low, sleeves and sashes floating. In this row nothing the boss holds rises above the top of the head, and the eyes stay open.
- Row 2 – moving, a 4-frame cycle: gliding forward lightly on her toes, the sword trailing, sashes streaming back.
- Row 3 – attack, 4 frames: a sword slash: sword drawn back, spinning in, a full forward slash with the arm extended, recovering.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 4. Xích Diễm Ma Tôn — lưu thành `boss_gbFire.png`

Boss Hoàng Kim (Hỏa). Gửi kèm: `art_in/hero_hoa_m.png`, rồi `art_in/gbFire.png`

```
The first attached image is the sprite sheet of a player character in my
game; the second is an illustration of a BOSS of the same game:
a fire demon lord. Draw a 2D sprite sheet of THE BOSS IN THE SECOND IMAGE,
keeping the design exactly (red and black armour with gold flame trim, black hair with a small flame-shaped crown, ragged black and red cape with burning edges, a broad blade of flame (the fire is part of the blade, kept close to it)).
If the illustration shows only the upper body, complete the legs and the
lower robe in the same style. Use the art style of the FIRST image: the same
dark outline, painted chibi shading, colour saturation and level of detail,
but a boss: about 3.5 heads tall, broader, imposing and menacing. Use the
first image only for its style: do not draw that character.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss, outfit,
size and scale, full body, strict SIDE VIEW FACING RIGHT in every pose,
all feet of the standing figures on the same ground line in each row. Wide empty
space between every figure and between the rows; nothing touches or overlaps,
weapons, hair and capes included.
- Row 1 – idle, 4 frames: standing with the flaming blade held low, the cape smouldering. In this row nothing the boss holds rises above the top of the head, and the eyes stay open.
- Row 2 – moving, a 4-frame cycle: charging forward, the blade trailing behind.
- Row 3 – attack, 4 frames: a heavy overhead slash: blade raised behind, swinging down, striking forward, recovering.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 5. Hắc Phong Lục Lâm Vương — lưu thành `boss_gbBandit.png`

Boss Hoàng Kim (Thổ). Gửi kèm: `art_in/hero_hoa_m.png`, rồi `art_in/gbBandit.png`

```
The first attached image is the sprite sheet of a player character in my
game; the second is an illustration of a BOSS of the same game:
a burly king of the greenwood outlaws. Draw a 2D sprite sheet of THE BOSS IN THE SECOND IMAGE,
keeping the design exactly (red headband, black beard, bare chest with a fur-trimmed brown coat, gold belt plates, bead necklace, tattered red cape, striped trousers, boots, a huge broad saber).
If the illustration shows only the upper body, complete the legs and the
lower robe in the same style. Use the art style of the FIRST image: the same
dark outline, painted chibi shading, colour saturation and level of detail,
but a boss: about 3.5 heads tall, broader, imposing and menacing. Use the
first image only for its style: do not draw that character.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss, outfit,
size and scale, full body, strict SIDE VIEW FACING RIGHT in every pose,
all feet of the standing figures on the same ground line in each row. Wide empty
space between every figure and between the rows; nothing touches or overlaps,
weapons, hair and capes included.
- Row 1 – idle, 4 frames: standing with legs apart, the huge saber held low, shoulders heaving. In this row nothing the boss holds rises above the top of the head, and the eyes stay open.
- Row 2 – moving, a 4-frame cycle: a heavy run, the saber dragged behind.
- Row 3 – attack, 4 frames: a huge saber chop: saber raised behind the head, swinging down, a full chop forward, recovering.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 6. Hắc Hổ Trại Chủ — lưu thành `boss_banditBoss.png`

Ngoại Thành Lạc An. Gửi kèm: `art_in/hero_hoa_m.png`, rồi `art_in/banditBoss.png`

```
The first attached image is the sprite sheet of a player character in my
game; the second is an illustration of a BOSS of the same game:
a fierce bandit chief. Draw a 2D sprite sheet of THE BOSS IN THE SECOND IMAGE,
keeping the design exactly (messy black hair with a red headband, beard, a tiger-pelt shoulder piece with the tiger head on it, dark grey robe open at the chest, red sash with a gold tiger buckle, black trousers, leather boots, a big broad saber).
If the illustration shows only the upper body, complete the legs and the
lower robe in the same style. Use the art style of the FIRST image: the same
dark outline, painted chibi shading, colour saturation and level of detail,
but a boss: about 3.5 heads tall, broader, imposing and menacing. Use the
first image only for its style: do not draw that character.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss, outfit,
size and scale, full body, strict SIDE VIEW FACING RIGHT in every pose,
all feet of the standing figures on the same ground line in each row. Wide empty
space between every figure and between the rows; nothing touches or overlaps,
weapons, hair and capes included.
- Row 1 – idle, 4 frames: standing with the big saber held low, shoulders heaving. In this row nothing the boss holds rises above the top of the head, and the eyes stay open.
- Row 2 – moving, a 4-frame cycle: a heavy run, the saber trailing behind.
- Row 3 – attack, 4 frames: a big saber slash: wind-up behind the head, mid-swing, a full slash forward, recovering.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 7. Thi Vương — lưu thành `boss_zombieKing.png`

Hắc Phong Động. Gửi kèm: `art_in/hero_hoa_m.png`, rồi `art_in/zombieKing.png`

```
The first attached image is the sprite sheet of a player character in my
game; the second is an illustration of a BOSS of the same game:
a jiangshi zombie king. Draw a 2D sprite sheet of THE BOSS IN THE SECOND IMAGE,
keeping the design exactly (grey-green dead skin, a tall black and purple official hat with a yellow paper talisman on the forehead (red scribble marks on it, no readable letters), dark purple burial robe with bronze armour plates, long grey claws; no weapon).
If the illustration shows only the upper body, complete the legs and the
lower robe in the same style. Use the art style of the FIRST image: the same
dark outline, painted chibi shading, colour saturation and level of detail,
but a boss: about 3.5 heads tall, broader, imposing and menacing. Use the
first image only for its style: do not draw that character.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss, outfit,
size and scale, full body, strict SIDE VIEW FACING RIGHT in every pose,
all feet of the standing figures on the same ground line in each row. Wide empty
space between every figure and between the rows; nothing touches or overlaps,
weapons, hair and capes included.
- Row 1 – idle, 4 frames: standing stiffly with both arms stretched forward, swaying slightly. In this row nothing the boss holds rises above the top of the head, and the eyes stay open.
- Row 2 – moving, a 4-frame cycle: the jiangshi hop: both arms stretched forward, crouching, leaping up, in the air, landing on both feet together.
- Row 3 – attack, 4 frames: a claw swipe: both arms raised, lunging, claws raking forward, recovering.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 8. Huyết Ma Giáo Chủ — lưu thành `boss_demonLord.png`

Ma Giáo Tổng Đàn. Gửi kèm: `art_in/hero_hoa_m.png`, rồi `art_in/demonLord.png`

```
The first attached image is the sprite sheet of a player character in my
game; the second is an illustration of a BOSS of the same game:
the arrogant master of a blood cult. Draw a 2D sprite sheet of THE BOSS IN THE SECOND IMAGE,
keeping the design exactly (long black hair, gold horned crown, dark red robe with black lining and gold trim, gold shoulder guards, black boots; no weapon, fighting with his palms).
If the illustration shows only the upper body, complete the legs and the
lower robe in the same style. Use the art style of the FIRST image: the same
dark outline, painted chibi shading, colour saturation and level of detail,
but a boss: about 3.5 heads tall, broader, imposing and menacing. Use the
first image only for its style: do not draw that character.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss, outfit,
size and scale, full body, strict SIDE VIEW FACING RIGHT in every pose,
all feet of the standing figures on the same ground line in each row. Wide empty
space between every figure and between the rows; nothing touches or overlaps,
weapons, hair and capes included.
- Row 1 – idle, 4 frames: standing proudly with one palm raised at chest height, robe and hair swaying. In this row nothing the boss holds rises above the top of the head, and the eyes stay open.
- Row 2 – moving, a 4-frame cycle: gliding forward fast, robe streaming back, one palm ready.
- Row 3 – attack, 4 frames: a palm strike: palm drawn back to the waist, stepping in, the palm thrust fully forward, recovering.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 9. Xích Sa Pháp Vương — lưu thành `boss_tvKing.png`

Tây Vực Cổ Đạo. Gửi kèm: `art_in/hero_hoa_m.png`, rồi `art_in/tvKing.png`

```
The first attached image is the sprite sheet of a player character in my
game; the second is an illustration of a BOSS of the same game:
a desert fire-cult high priest. Draw a 2D sprite sheet of THE BOSS IN THE SECOND IMAGE,
keeping the design exactly (tall gold and red crown, dark beard, layered red robe with gold sun ornaments, gold bracelets, a golden staff topped with a fire bowl (the small flame stays attached to the staff)).
If the illustration shows only the upper body, complete the legs and the
lower robe in the same style. Use the art style of the FIRST image: the same
dark outline, painted chibi shading, colour saturation and level of detail,
but a boss: about 3.5 heads tall, broader, imposing and menacing. Use the
first image only for its style: do not draw that character.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss, outfit,
size and scale, full body, strict SIDE VIEW FACING RIGHT in every pose,
all feet of the standing figures on the same ground line in each row. Wide empty
space between every figure and between the rows; nothing touches or overlaps,
weapons, hair and capes included.
- Row 1 – idle, 4 frames: standing solemnly, the staff held upright beside him, no taller than his crown. In this row nothing the boss holds rises above the top of the head, and the eyes stay open.
- Row 2 – moving, a 4-frame cycle: striding forward, the staff carried low, the robe streaming back.
- Row 3 – attack, 4 frames: a staff strike: staff drawn back, swinging, the fire bowl thrust fully forward, recovering.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 10. Vạn Độc Cổ Vương — lưu thành `boss_mcKing.png`

Miêu Cương Cổ Lâm. Gửi kèm: `art_in/hero_hoa_m.png`, rồi `art_in/mcKing.png`

```
The first attached image is the sprite sheet of a player character in my
game; the second is an illustration of a BOSS of the same game:
a Miao poison sorcerer king. Draw a 2D sprite sheet of THE BOSS IN THE SECOND IMAGE,
keeping the design exactly (big silver headdress with buffalo horns and purple tassels, long thin black beard, purple and dark green embroidered robe, large layered silver necklace, clawed hands; no weapon).
If the illustration shows only the upper body, complete the legs and the
lower robe in the same style. Use the art style of the FIRST image: the same
dark outline, painted chibi shading, colour saturation and level of detail,
but a boss: about 3.5 heads tall, broader, imposing and menacing. Use the
first image only for its style: do not draw that character.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss, outfit,
size and scale, full body, strict SIDE VIEW FACING RIGHT in every pose,
all feet of the standing figures on the same ground line in each row. Wide empty
space between every figure and between the rows; nothing touches or overlaps,
weapons, hair and capes included.
- Row 1 – idle, 4 frames: standing hunched with clawed hands raised at chest height, silver pendants swaying. In this row nothing the boss holds rises above the top of the head, and the eyes stay open.
- Row 2 – moving, a 4-frame cycle: a quick prowling run, robe and tassels streaming back.
- Row 3 – attack, 4 frames: a claw grab: both hands drawn back, lunging, both claws thrust forward, recovering.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 11. Thiên Ma Lão Tổ — lưu thành `boss_heavenDemon.png`

Hoa Sơn Tuyệt Đỉnh. Gửi kèm: `art_in/hero_hoa_m.png`, rồi `art_in/heavenDemon.png`

```
The first attached image is the sprite sheet of a player character in my
game; the second is an illustration of a BOSS of the same game:
an ancient demon patriarch. Draw a 2D sprite sheet of THE BOSS IN THE SECOND IMAGE,
keeping the design exactly (very long flowing white hair, pale old face, tattered dark purple robe with violet trim, a dark dented old sword).
If the illustration shows only the upper body, complete the legs and the
lower robe in the same style. Use the art style of the FIRST image: the same
dark outline, painted chibi shading, colour saturation and level of detail,
but a boss: about 3.5 heads tall, broader, imposing and menacing. Use the
first image only for its style: do not draw that character.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss, outfit,
size and scale, full body, strict SIDE VIEW FACING RIGHT in every pose,
all feet of the standing figures on the same ground line in each row. Wide empty
space between every figure and between the rows; nothing touches or overlaps,
weapons, hair and capes included.
- Row 1 – idle, 4 frames: standing calmly with the sword held low, white hair and torn robe drifting. In this row nothing the boss holds rises above the top of the head, and the eyes stay open.
- Row 2 – moving, a 4-frame cycle: gliding forward fast, the sword trailing, hair streaming back.
- Row 3 – attack, 4 frames: a sword slash: sword drawn back, mid-swing, a full slash forward with the arm extended, recovering.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 12. Cửu U Ma Tôn — lưu thành `boss_abyssLord.png`

Cửu U Ma Vực. Gửi kèm: `art_in/hero_hoa_m.png`, rồi `art_in/abyssLord.png`

```
The first attached image is the sprite sheet of a player character in my
game; the second is an illustration of a BOSS of the same game:
a demon lord of the abyss. Draw a 2D sprite sheet of THE BOSS IN THE SECOND IMAGE,
keeping the design exactly (long black hair, black spiked crown with red gems, black thorn-shaped armour over a black and crimson robe, a ragged crimson cape, pale clawed hands; no weapon).
If the illustration shows only the upper body, complete the legs and the
lower robe in the same style. Use the art style of the FIRST image: the same
dark outline, painted chibi shading, colour saturation and level of detail,
but a boss: about 3.5 heads tall, broader, imposing and menacing. Use the
first image only for its style: do not draw that character.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss, outfit,
size and scale, full body, strict SIDE VIEW FACING RIGHT in every pose,
all feet of the standing figures on the same ground line in each row. Wide empty
space between every figure and between the rows; nothing touches or overlaps,
weapons, hair and capes included.
- Row 1 – idle, 4 frames: standing menacingly with one clawed hand raised at chest height, the cape drifting. In this row nothing the boss holds rises above the top of the head, and the eyes stay open.
- Row 2 – moving, a 4-frame cycle: gliding forward fast, the cape streaming back, claws ready.
- Row 3 – attack, 4 frames: a claw strike: arm drawn back, lunging, the claw raking fully forward, recovering.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 13. Huyết Hải Ma Đế — lưu thành `boss_hhLord.png`

U Minh Huyết Hải, Huyết Hải Cấm Địa. Gửi kèm: `art_in/hero_hoa_m.png`, rồi `art_in/hhLord.png`

```
The first attached image is the sprite sheet of a player character in my
game; the second is an illustration of a BOSS of the same game:
a blood sea demon emperor. Draw a 2D sprite sheet of THE BOSS IN THE SECOND IMAGE,
keeping the design exactly (long black hair, tall black and gold imperial crown with red beads, very wide blood-red robe with black and gold dragon-scale panels, hands stained red, black boots; no weapon).
If the illustration shows only the upper body, complete the legs and the
lower robe in the same style. Use the art style of the FIRST image: the same
dark outline, painted chibi shading, colour saturation and level of detail,
but a boss: about 3.5 heads tall, broader, imposing and menacing. Use the
first image only for its style: do not draw that character.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss, outfit,
size and scale, full body, strict SIDE VIEW FACING RIGHT in every pose,
all feet of the standing figures on the same ground line in each row. Wide empty
space between every figure and between the rows; nothing touches or overlaps,
weapons, hair and capes included.
- Row 1 – idle, 4 frames: standing like an emperor with both wide sleeves spread low, robe swaying. In this row nothing the boss holds rises above the top of the head, and the eyes stay open.
- Row 2 – moving, a 4-frame cycle: gliding forward, the wide sleeves and robe streaming back.
- Row 3 – attack, 4 frames: a double palm blast: both hands drawn to the waist, stepping in, both palms thrust fully forward, recovering. No blast effect, only the body.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

---

## Boss dạng thú (8 con)

### 14. Thanh Xà Vương — lưu thành `boss_snakeKing.png`

Tử Trúc Lâm. Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/snakeKing.png`

```
The first attached image is a sprite sheet of a horse in my game; the second
is an illustration of a BOSS of the same game: a giant green serpent king. Draw a 2D
sprite sheet of THE BOSS IN THE SECOND IMAGE, keeping the design exactly
(dark green scales, a pale yellow belly, red and green spiny crest, yellow eyes, red forked tongue; no legs).
Leave out the scenery of the illustration. Use the art style of the FIRST
image: the same outline weight, painted shading, colour saturation and level
of detail, with sturdy game-sprite proportions (a slightly big head), but
huge, powerful and menacing, not cute. Use the first image only for its
style: do not draw the horse. No rider, no person, no saddle.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss at the
same size and scale, whole body visible, strict SIDE VIEW with the head
facing RIGHT in every figure, the coils of every figure resting on the same ground line in each row.
Keep each figure compact, about as wide as it is tall. Wide empty space
between every figure and between the rows; nothing touches or overlaps,
tails and horns included.
- Row 1 – idle, 4 frames: reared up on its coils like a cobra, the head high: swaying, the tongue flicking. The eyes stay open.
- Row 2 – moving, a 4-frame cycle: slithering forward: the body moving in waves, the head held up in front.
- Row 3 – attack, 4 frames: a bite: head drawn back high, striking forward, jaws wide open fully extended, drawing back.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 15. Cự Hạt Vương — lưu thành `boss_scorpionKing.png`

Hoàng Sa Mạc. Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/scorpionKing.png`

```
The first attached image is a sprite sheet of a horse in my game; the second
is an illustration of a BOSS of the same game: a giant scorpion king. Draw a 2D
sprite sheet of THE BOSS IN THE SECOND IMAGE, keeping the design exactly
(dark red-brown armour plates with golden edges, two huge claws, yellow eyes, a long tail curled up over the back with a glowing orange stinger).
Leave out the scenery of the illustration. Use the art style of the FIRST
image: the same outline weight, painted shading, colour saturation and level
of detail, with sturdy game-sprite proportions (a slightly big head), but
huge, powerful and menacing, not cute. Use the first image only for its
style: do not draw the horse. No rider, no person, no saddle.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss at the
same size and scale, whole body visible, strict SIDE VIEW with the head
facing RIGHT in every figure, all feet of the standing figures on the same ground line in each row.
Keep each figure compact, about as wide as it is tall. Wide empty space
between every figure and between the rows; nothing touches or overlaps,
tails and horns included.
- Row 1 – idle, 4 frames: standing on its eight legs, the claws opening and closing, the raised tail swaying. The eyes stay open.
- Row 2 – moving, a 4-frame cycle: scuttling forward: the legs stepping in alternate groups, the claws held in front.
- Row 3 – attack, 4 frames: a sting: the tail drawn back, whipping over the head, the stinger thrust far forward with the claws open, drawing back.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 16. Tuyết Sơn Yêu Vương — lưu thành `boss_yetiKing.png`

Băng Tuyết Nguyên. Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/yetiKing.png`

```
The first attached image is a sprite sheet of a horse in my game; the second
is an illustration of a BOSS of the same game: a huge yeti king walking on two legs. Draw a 2D
sprite sheet of THE BOSS IN THE SECOND IMAGE, keeping the design exactly
(shaggy white and pale blue fur, ice crystals on the shoulders, fur and leather loincloth with a beast-skull belt, huge blue-grey clawed hands, fanged mouth).
Leave out the scenery of the illustration. Use the art style of the FIRST
image: the same outline weight, painted shading, colour saturation and level
of detail, with sturdy game-sprite proportions (a slightly big head), but
huge, powerful and menacing, not cute. Use the first image only for its
style: do not draw the horse. No rider, no person, no saddle.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss at the
same size and scale, whole body visible, strict SIDE VIEW with the head
facing RIGHT in every figure, all feet of the standing figures on the same ground line in each row.
Keep each figure compact, about as wide as it is tall. Wide empty space
between every figure and between the rows; nothing touches or overlaps,
tails and horns included.
- Row 1 – idle, 4 frames: standing hunched with the long arms hanging, chest heaving. The eyes stay open.
- Row 2 – moving, a 4-frame cycle: a lumbering heavy run, the long arms swinging.
- Row 3 – attack, 4 frames: a ground smash: both fists raised above the head, swinging down, both fists hitting the ground in front, rising.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 17. Hỏa Kỳ Lân — lưu thành `boss_kylin.png`

Hỏa Diệm Sơn. Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/kylin.png`

```
The first attached image is a sprite sheet of a horse in my game; the second
is an illustration of a BOSS of the same game: a mighty adult fire qilin. Draw a 2D
sprite sheet of THE BOSS IN THE SECOND IMAGE, keeping the design exactly
(red scales, golden chest, teal horns and hooves, a huge golden-orange flame mane and tail (the flames are part of its body, kept attached); fully grown and majestic, not a cub).
Leave out the scenery of the illustration. Use the art style of the FIRST
image: the same outline weight, painted shading, colour saturation and level
of detail, with sturdy game-sprite proportions (a slightly big head), but
huge, powerful and menacing, not cute. Use the first image only for its
style: do not draw the horse. No rider, no person, no saddle.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss at the
same size and scale, whole body visible, strict SIDE VIEW with the head
facing RIGHT in every figure, all feet of the standing figures on the same ground line in each row.
Keep each figure compact, about as wide as it is tall. Wide empty space
between every figure and between the rows; nothing touches or overlaps,
tails and horns included.
- Row 1 – idle, 4 frames: standing on all four hooves: breathing, mane and tail flickering, the head dipping slightly. The eyes stay open.
- Row 2 – moving, a 4-frame cycle: running: a 4-frame gallop (legs gathered, front legs reaching, fully stretched, back legs pushing off).
- Row 3 – attack, 4 frames: a stamp: rearing up, front hooves high, stamping down with the head thrust forward and jaws open, recovering.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 18. Băng Ngọc Kỳ Lân — lưu thành `boss_klKylin.png`

Côn Lôn Tiên Cảnh. Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/klKylin.png`

```
The first attached image is a sprite sheet of a horse in my game; the second
is an illustration of a BOSS of the same game: a mighty adult ice-jade qilin. Draw a 2D
sprite sheet of THE BOSS IN THE SECOND IMAGE, keeping the design exactly
(white and ice-blue scales, golden antler horns, jade plates with gold trim on the shoulders and flanks, flowing pale blue mane and tail; fully grown and majestic, not a cub).
Leave out the scenery of the illustration. Use the art style of the FIRST
image: the same outline weight, painted shading, colour saturation and level
of detail, with sturdy game-sprite proportions (a slightly big head), but
huge, powerful and menacing, not cute. Use the first image only for its
style: do not draw the horse. No rider, no person, no saddle.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss at the
same size and scale, whole body visible, strict SIDE VIEW with the head
facing RIGHT in every figure, all feet of the standing figures on the same ground line in each row.
Keep each figure compact, about as wide as it is tall. Wide empty space
between every figure and between the rows; nothing touches or overlaps,
tails and horns included.
- Row 1 – idle, 4 frames: standing on all four hooves: breathing, mane and tail drifting, the head dipping slightly. The eyes stay open.
- Row 2 – moving, a 4-frame cycle: running: a 4-frame gallop (legs gathered, front legs reaching, fully stretched, back legs pushing off).
- Row 3 – attack, 4 frames: a horn charge: head lowered back, springing forward, the horns thrust fully forward, recovering. No icy breath.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 19. Bạch Long Vương — lưu thành `boss_whiteDragon.png`

Vân Vụ Sơn. Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/whiteDragon.png`

```
The first attached image is a sprite sheet of a horse in my game; the second
is an illustration of a BOSS of the same game: a giant white Chinese dragon king. Draw a 2D
sprite sheet of THE BOSS IN THE SECOND IMAGE, keeping the design exactly
(pearl-white scales, golden horns, golden mane and back spines, long whiskers, golden claws, a broken dark iron chain with a faint violet tint round its neck).
Leave out the scenery of the illustration. Use the art style of the FIRST
image: the same outline weight, painted shading, colour saturation and level
of detail, with sturdy game-sprite proportions (a slightly big head), but
huge, powerful and menacing, not cute. Use the first image only for its
style: do not draw the horse. No rider, no person, no saddle.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss at the
same size and scale, whole body visible, strict SIDE VIEW with the head
facing RIGHT in every figure, the lowest coil of every figure on the same ground line in each row.
Keep each figure compact, about as wide as it is tall. Wide empty space
between every figure and between the rows; nothing touches or overlaps,
tails and horns included.
- Row 1 – idle, 4 frames: the front of the body reared up in an S, the head high, the rest coiled below: swaying, whiskers drifting. The eyes stay open.
- Row 2 – moving, a 4-frame cycle: flying forward low: the long body moving in waves, the head in front.
- Row 3 – attack, 4 frames: a bite: head drawn back high, shooting forward, jaws wide open fully extended, drawing back.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 20. Đông Hải Long Vương — lưu thành `boss_seaDragon.png`

Đông Hải Quần Đảo. Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/seaDragon.png`

```
The first attached image is a sprite sheet of a horse in my game; the second
is an illustration of a BOSS of the same game: a giant sea dragon king. Draw a 2D
sprite sheet of THE BOSS IN THE SECOND IMAGE, keeping the design exactly
(teal and deep blue scales, pale belly, golden horns, turquoise fins along the back and behind the cheeks, pale green beard and whiskers).
Leave out the scenery of the illustration. Use the art style of the FIRST
image: the same outline weight, painted shading, colour saturation and level
of detail, with sturdy game-sprite proportions (a slightly big head), but
huge, powerful and menacing, not cute. Use the first image only for its
style: do not draw the horse. No rider, no person, no saddle.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss at the
same size and scale, whole body visible, strict SIDE VIEW with the head
facing RIGHT in every figure, the lowest coil of every figure on the same ground line in each row.
Keep each figure compact, about as wide as it is tall. Wide empty space
between every figure and between the rows; nothing touches or overlaps,
tails and horns included.
- Row 1 – idle, 4 frames: the front of the body reared up in an S, the head high, the rest coiled below: swaying, the fins opening and closing. The eyes stay open.
- Row 2 – moving, a 4-frame cycle: swimming forward through the air: the long body moving in waves, the head in front.
- Row 3 – attack, 4 frames: a bite: head drawn back high, shooting forward, jaws wide open fully extended, drawing back.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```

### 21. Hàn Nguyệt Băng Long — lưu thành `boss_fdDragon.png`

Boss sự kiện lễ. Gửi kèm: `art_in/ride_nau.png`, rồi `art_in/fdDragon.png`

```
The first attached image is a sprite sheet of a horse in my game; the second
is an illustration of a BOSS of the same game: a giant ice dragon. Draw a 2D
sprite sheet of THE BOSS IN THE SECOND IMAGE, keeping the design exactly
(translucent ice-blue scales, jagged ice-crystal spines along the back, white frosty mane, golden branching horns, icy claws).
Leave out the scenery of the illustration. Use the art style of the FIRST
image: the same outline weight, painted shading, colour saturation and level
of detail, with sturdy game-sprite proportions (a slightly big head), but
huge, powerful and menacing, not cute. Use the first image only for its
style: do not draw the horse. No rider, no person, no saddle.

LAYOUT: exactly 3 rows × 4 figures = 12 figures, all the same boss at the
same size and scale, whole body visible, strict SIDE VIEW with the head
facing RIGHT in every figure, the lowest coil of every figure on the same ground line in each row.
Keep each figure compact, about as wide as it is tall. Wide empty space
between every figure and between the rows; nothing touches or overlaps,
tails and horns included.
- Row 1 – idle, 4 frames: the front of the body reared up in an S, the head high, the rest coiled below: swaying, the mane drifting. The eyes stay open.
- Row 2 – moving, a 4-frame cycle: flying forward low: the long body moving in waves, the head in front.
- Row 3 – attack, 4 frames: a bite: head drawn back high, shooting forward, jaws wide open fully extended, drawing back. No icy breath.

No shadows, no ground, no scenery, no clouds, no water, no smoke, no motion
lines, no loose effects. Fully transparent background (no white haze or glow
around the figures), no text, no letters, no numbers, no frame borders, no
grid lines.
```
