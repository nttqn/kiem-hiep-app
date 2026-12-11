# Thử nghiệm: sprite sheet nhân vật chính (nhánh `sprite-hero`)

Mỗi phái/giới tính là **một ảnh**: 3 hàng × 4 tư thế, nhìn ngang, quay mặt
sang **phải** (game tự lật khi đi sang trái).

| Hàng | Động tác | Game dùng khi |
|---|---|---|
| 1 | Đứng thở (idle) | đứng yên, 4 hình/giây |
| 2 | Chạy (run) | đang di chuyển, 4 hình = 1 sải chân |
| 3 | Đánh (attack) | mỗi đòn đánh, 4 hình trong ~0,33 s |

Cách làm:

1. Mở một cuộc chat ChatGPT mới, **gửi kèm** `art_in/sect_hoa_m.png` (chân dung
   phái) để ChatGPT giữ đúng trang phục, rồi dán prompt bên dưới.
2. Tải PNG, đặt tên `hero_hoa_m.png`, bỏ vào `art_in/`.
3. Chạy `node tool/hero_sheet.js . <thư mục xem trước>` → ra
   `assets/art/hero/hero_hoa_m.webp` + `.json`, và ảnh xem trước có vạch đỏ
   (chân) và vạch xanh (tâm thân) để kiểm tra các hình có thẳng hàng không.
4. Vào trận với nhân vật phái Hỏa nam: nhân vật vẽ bằng sprite. Phái chưa có
   sheet vẫn dùng hình vẽ code như cũ.

Công cụ tự tìm 12 hình theo khoảng trống giữa chúng, nên lưới không cần đều;
chỉ cần **các hình không chạm nhau** và mỗi hàng đúng 4 hình. Nền trong suốt
là tốt nhất; nền trắng/nền ô ca-rô giả cũng được (công cụ tự xóa).

Ảnh hỏng thường gặp và câu sửa:
- Nhân vật khác nhau giữa các hình → "keep the exact same character, outfit and
  colours in all 12 poses".
- Quay mặt sang trái/nhìn thẳng → "all poses in strict side view facing right".
- Hình dính nhau → "leave wide empty space between every pose".
- Thiếu/thừa hình → "exactly 4 poses per row, 3 rows".

---

## Liệt Hỏa Bang – nam — lưu thành `hero_hoa_m.png`

```
Create a 2D game sprite sheet of ONE character, matching the outfit of the
attached portrait: a young male wuxia swordsman of a fire sect — red robe with
dark brown/black trim, dark brown trousers, black hair in a topknot, an
orange-gold headband whose two tails flutter behind, a broad curved saber
(dao) with a pale steel blade.

STYLE: polished painted mobile-RPG chibi, about 3 heads tall (big head, small
body) so it reads clearly at small size in a top-down action game; thick dark
brown outline, glossy rich colours, soft shading, lit from the top left.

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; nothing touches or
overlaps; no shadows on the ground, no effects that join two figures.
- Row 1 – idle: standing ready, saber held low; 4 frames of a gentle breathing
  loop (chest rises, headband tails sway).
- Row 2 – run: a 4-frame running cycle (contact, passing, contact with the
  other leg, passing), body leaning forward, saber trailing behind.
- Row 3 – attack: a 4-frame forward saber slash: wind-up with the saber raised
  behind the head, mid-swing, full horizontal slash forward with arm extended,
  recovery.

Transparent background, no text, no letters, no numbers, no frame borders, no
grid lines.
```

## Liệt Hỏa Bang – nữ — lưu thành `hero_hoa_f.png`

Gửi kèm **2 ảnh**: `art_in/hero_hoa_m.png` (sheet nam đã đạt, để giữ đúng nét vẽ
và cỡ) và `art_in/sect_hoa_f.png` (chân dung nữ, để lấy trang phục).

```
Create a 2D game sprite sheet of ONE character. Match the art style, outline,
chibi proportions, figure size and layout of the attached male sprite sheet
EXACTLY, but the character is the female version from the attached portrait:
a young female wuxia swordswoman of a fire sect — red robe with black and gold
cloud-pattern trim and white under-layers, wide sleeves with black bracers,
red sash with a gold lion-head buckle and a gold gourd with red tassels, loose
black trousers, dark boots wrapped with red ribbons; long black hair tied high
in a bun with a red flower hair ornament, loose locks flowing behind, an
orange-red headband whose two tails flutter behind, small red earrings, a
confident smile; a broad curved saber (dao) with a pale steel blade and a red
tassel on the hilt.

STYLE: polished painted mobile-RPG chibi, about 3 heads tall (big head, small
body), same as the attached sheet; thick dark brown outline, glossy rich
colours, soft shading, lit from the top left.

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; nothing touches or
overlaps; no shadows on the ground, no fire effects, no glow that joins two
figures.
- Row 1 – idle: standing ready, saber held low; 4 frames of a gentle breathing
  loop (chest rises, hair and headband tails sway).
- Row 2 – run: a 4-frame running cycle (contact, passing, contact with the
  other leg, passing), body leaning forward, saber trailing behind.
- Row 3 – attack: a 4-frame forward saber slash: wind-up with the saber raised
  behind the head, mid-swing, full horizontal slash forward with arm extended,
  recovery.

Transparent background, no text, no letters, no numbers, no frame borders, no
grid lines.
```

## Kim Cang Tự – nam — lưu thành `hero_kim_m.png`

Gửi kèm **2 ảnh**: `art_in/hero_hoa_m.png` (sheet đã đạt, để giữ nét vẽ và cỡ)
và `art_in/sect_kim_m.png` (chân dung, để lấy trang phục).

Ở hàng đứng, gậy phải cầm **chéo thấp, không cao quá đầu**: công cụ lấy chiều
cao hình đứng làm chuẩn, gậy dựng đứng sẽ làm nhân vật bị thu nhỏ.

```
Create a 2D game sprite sheet of ONE character. Match the art style, outline,
chibi proportions, figure size and layout of the attached sprite sheet
EXACTLY, but the character is the one from the attached portrait: a young
bald Buddhist warrior monk — saffron-orange robe with gold cloud patterns and
a dark red sash over one shoulder, white under-robe, a red and black belt with
a gold lotus buckle and a gold bead with a cream tassel, loose white trousers,
legs wrapped in white and dark-brown cloth bands, dark cloth shoes, a big
string of dark brown prayer beads around the neck, calm determined face; he
fights with a long dark wooden monk's staff topped with a gold ringed
khakkhara head (gold rings hanging from it) and a gold cap on the bottom end.

STYLE: polished painted mobile-RPG chibi, about 3 heads tall (big head, small
body), same as the attached sheet; thick dark brown outline, glossy rich
colours, soft shading, lit from the top left.

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; the staff of one
figure must never reach or overlap the next figure; nothing touches; no
shadows on the ground, no glow or aura, no effects that join two figures.
- Row 1 – idle: standing ready in a low stance, staff held diagonally across
  the body pointing forward and down, the staff top NOT higher than his head;
  4 frames of a gentle breathing loop (chest rises, sash and robe sway).
- Row 2 – run: a 4-frame running cycle (contact, passing, contact with the
  other leg, passing), body leaning forward, staff held level at hip height
  pointing back, robe flowing behind.
- Row 3 – attack: a 4-frame forward staff strike: wind-up with the staff
  raised high behind him in both hands, swinging over, full forward strike
  with the staff head down in front at waist height and the gold rings
  flying, recovery back to stance.

Transparent background, no text, no letters, no numbers, no frame borders, no
grid lines.
```

## Kim Cang Tự – nữ — lưu thành `hero_kim_f.png`

Gửi kèm **2 ảnh**: `art_in/hero_kim_m.png` (sheet nhà sư nam đã đạt, để giữ nét
vẽ, cỡ, cách cầm gậy) và `art_in/sect_kim_f.png` (chân dung, để lấy trang phục).

```
Create a 2D game sprite sheet of ONE character. Match the art style, outline,
chibi proportions, figure size, layout and staff poses of the attached male
monk sprite sheet EXACTLY, but the character is the female version from the
attached portrait: a young Buddhist warrior nun — a soft grey cloth nun's cap
covering her hair, its two long grey ties fluttering behind, short dark hair
showing at the temples, calm serene face; saffron-orange robe with gold cloud
patterns and a dark red sash over one shoulder, white under-robe, red and
black belt with a gold lotus buckle and a gold bead with cream tassels, loose
white trousers, legs wrapped in white and dark-brown cloth bands, dark cloth
shoes, a string of dark brown prayer beads around the neck; she fights with
the same long dark wooden monk's staff topped with a gold ringed khakkhara
head and a gold cap on the bottom end.

STYLE: polished painted mobile-RPG chibi, about 3 heads tall (big head, small
body), same as the attached sheet; thick dark brown outline, glossy rich
colours, soft shading, lit from the top left.

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; the staff of one
figure must never reach or overlap the next figure; nothing touches; no
shadows on the ground, no glow or aura, no effects that join two figures.
- Row 1 – idle: standing ready in a low stance, staff held diagonally across
  the body pointing forward and down, the staff top NOT higher than her head;
  4 frames of a gentle breathing loop (chest rises, cap ties and robe sway).
- Row 2 – run: a 4-frame running cycle (contact, passing, contact with the
  other leg, passing), body leaning forward, staff held level at hip height,
  cap ties and robe flowing behind.
- Row 3 – attack: a 4-frame forward staff strike: wind-up with the staff
  raised high behind her in both hands, swinging over, full forward strike
  with the staff head down in front at waist height and the gold rings
  flying, recovery back to stance.

Transparent background, no text, no letters, no numbers, no frame borders, no
grid lines.
```

## Bách Độc Môn – nam — lưu thành `hero_moc_m.png`

Gửi kèm **2 ảnh**: `art_in/hero_hoa_m.png` (sheet nam đã đạt, để giữ nét vẽ và
cỡ) và `art_in/sect_moc_m.png` (chân dung, để lấy trang phục).

Phái này đánh xa bằng phi tiêu: game tự vẽ phi tiêu bay ra, nên trong sprite
**chỉ vẽ động tác ném**, không vẽ phi tiêu đang bay hay khói độc.

```
Create a 2D game sprite sheet of ONE character. Match the art style, outline,
chibi proportions, figure size and layout of the attached sprite sheet
EXACTLY, but the character is the one from the attached portrait: a young
male poison-sect assassin — black cloth mask over the nose and mouth, sharp
eyes, black hair in a high topknot tied with a purple ribbon whose tails
flutter behind; dark green robe with purple trim and pale purple cloud
patterns, wide sleeves, black leather bracers with silver bands, purple and
dark sash with brown leather straps holding a round green glowing poison
flask, two small purple vials and a purple pouch; loose black trousers, black
boots with silver plates and purple wraps. He fights by throwing slim steel
darts with purple-wrapped handles, holding a fan of 3 darts in his throwing
hand.

STYLE: polished painted mobile-RPG chibi, about 3 heads tall (big head, small
body), same as the attached sheet; thick dark brown outline, glossy rich
colours, soft shading, lit from the top left.

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; nothing touches
or overlaps; no shadows on the ground, no poison smoke, no glow or aura, no
flying darts, no effects that join two figures.
- Row 1 – idle: light crouched ready stance, darts held at chest height in
  the front hand, other hand low; 4 frames of a gentle breathing loop (chest
  rises, ribbon and robe sway).
- Row 2 – run: a 4-frame light, sneaky running cycle (contact, passing,
  contact with the other leg, passing), body leaning low and forward, darts
  held back by the hip, robe and ribbon flowing behind.
- Row 3 – attack: a 4-frame dart throw: wind-up with the throwing arm drawn
  back past the ear, step forward, arm whipping forward fully extended with
  the hand open just after release (darts already gone from the hand),
  recovery with a fresh fan of darts back in the hand.

Transparent background, no text, no letters, no numbers, no frame borders, no
grid lines.
```

## Bách Độc Môn – nữ — lưu thành `hero_moc_f.png`

Gửi kèm **2 ảnh**: `art_in/hero_moc_m.png` (sheet nam cùng phái đã đạt, để giữ
nét vẽ, cỡ và động tác ném) và `art_in/sect_moc_f.png` (chân dung, để lấy trang
phục). Bản nữ **không đeo khăn che mặt**, giống chân dung.

```
Create a 2D game sprite sheet of ONE character. Match the art style, outline,
chibi proportions, figure size, layout and dart-throwing poses of the
attached male sprite sheet EXACTLY, but the character is the female version
from the attached portrait: a young female poison-sect assassin with NO face
mask, a sly confident smile; long dark brown hair tied up in a high bun with
a silver hairpin, a purple flower with green leaves and a purple ribbon whose
tails flutter behind, loose long locks flowing down her back, small silver
earrings; dark green robe with purple trim, pale purple cloud patterns and
yellow-green leaf embroidery on the sleeves, wide flowing sleeves, black
leather bracers with silver bands, purple and dark sash with a silver buckle
and brown leather straps holding a round green glowing poison flask, two
small purple vials and a purple pouch; loose black trousers, black boots with
silver plates and purple wraps. She fights by throwing slim steel darts with
purple-wrapped handles, holding a fan of 3 darts in her throwing hand.

STYLE: polished painted mobile-RPG chibi, about 3 heads tall (big head, small
body), same as the attached sheet; thick dark brown outline, glossy rich
colours, soft shading, lit from the top left.

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; nothing touches
or overlaps; no shadows on the ground, no poison smoke, no glow or aura, no
flying darts, no effects that join two figures.
- Row 1 – idle: light crouched ready stance, darts held at chest height in
  the front hand, other hand low; 4 frames of a gentle breathing loop (chest
  rises, hair, ribbon and sleeves sway).
- Row 2 – run: a 4-frame light, sneaky running cycle (contact, passing,
  contact with the other leg, passing), body leaning low and forward, darts
  held back by the hip, hair, sleeves and ribbon flowing behind.
- Row 3 – attack: a 4-frame dart throw: wind-up with the throwing arm drawn
  back past the ear, step forward, arm whipping forward fully extended with
  the hand open just after release (darts already gone from the hand),
  recovery with a fresh fan of darts back in the hand.

Transparent background, no text, no letters, no numbers, no frame borders, no
grid lines.
```

## Bích Thủy Am – nam — lưu thành `hero_thuy_m.png`

Gửi kèm **2 ảnh**: `art_in/hero_hoa_m.png` (sheet nam đã đạt, để giữ nét vẽ và
cỡ) và `art_in/sect_thuy_m.png` (chân dung, để lấy trang phục).

Phái này đánh xa bằng kiếm khí: game tự vẽ luồng kiếm khí bay ra, nên sprite
**chỉ vẽ động tác đâm kiếm phóng khí**, không vẽ nước, băng hay luồng sáng.

```
Create a 2D game sprite sheet of ONE character. Match the art style, outline,
chibi proportions, figure size and layout of the attached sprite sheet
EXACTLY, but the character is the one from the attached portrait: a young
elegant male swordsman of a water sect — long black hair in a high topknot
with a silver crown pin set with a blue gem, a light-blue ribbon fluttering
behind, long loose locks down his back, calm noble face; flowing white robe
with wide sleeves and wave-shaped light-blue cloud patterns, a deep blue
inner robe panel, silver shoulder ornament with a blue gem, navy and silver
sash with a silver gem buckle, a jade ring pendant with light-blue tassels;
dark navy trousers, navy boots with silver plates and small blue gems,
dark bracers with silver bands. He fights with a straight double-edged jian
sword with a pale icy-blue blade, silver crossguard with a blue gem and a
light-blue tassel on the pommel.

STYLE: polished painted mobile-RPG chibi, about 3 heads tall (big head, small
body), same as the attached sheet; thick dark brown outline, glossy rich
colours, soft shading, lit from the top left.

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; nothing touches
or overlaps; no shadows on the ground, no water splashes, no ice crystals, no
glow or aura, no sword-energy trails, no effects that join two figures.
- Row 1 – idle: graceful ready stance, sword held low pointing forward and
  down, the other hand in a two-finger sword mudra at the chest; 4 frames of
  a gentle breathing loop (chest rises, ribbon, hair and sleeves sway).
- Row 2 – run: a 4-frame light, graceful running cycle (contact, passing,
  contact with the other leg, passing), body leaning forward, sword held back
  low behind him, sleeves and ribbon flowing behind.
- Row 3 – attack: a 4-frame ranged sword strike: draw the sword back beside
  the head with the two-finger mudra pointing forward, step in, full straight
  forward thrust with the arm and sword level and fully extended toward the
  target, recovery back to stance.

Transparent background, no text, no letters, no numbers, no frame borders, no
grid lines.
```

## Bích Thủy Am – nữ — lưu thành `hero_thuy_f.png`

Gửi kèm **2 ảnh**: `art_in/hero_thuy_m.png` (sheet nam cùng phái đã đạt, để giữ
nét vẽ, cỡ và động tác đâm kiếm) và `art_in/sect_thuy_f.png` (chân dung, để lấy
trang phục).

```
Create a 2D game sprite sheet of ONE character. Match the art style, outline,
chibi proportions, figure size, layout and sword poses of the attached male
sprite sheet EXACTLY, but the character is the female version from the
attached portrait: a young elegant swordswoman of a water sect, gentle smile;
long dark brown hair in a high bun with a silver hairpin set with a blue gem
and a pale blue flower, a light-blue ribbon fluttering behind, long loose
locks flowing down her back, small blue gem earrings; flowing white robe
with wide sleeves, light-blue lotus and wave patterns, a deep blue skirt
panel with white wave patterns, silver shoulder ornament with a blue gem,
navy and silver sash with a silver gem buckle, a jade ring pendant with
light-blue tassels; tall navy boots with silver plates and small blue gems,
navy bracers with silver bands. She fights with a straight double-edged jian
sword with a pale icy-blue blade, silver crossguard with a blue gem and a
light-blue tassel on the pommel.

STYLE: polished painted mobile-RPG chibi, about 3 heads tall (big head, small
body), same as the attached sheet; thick dark brown outline, glossy rich
colours, soft shading, lit from the top left.

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; nothing touches
or overlaps; no shadows on the ground, no water splashes, no ice crystals, no
glow or aura, no sword-energy trails, no effects that join two figures.
- Row 1 – idle: graceful ready stance, sword held low pointing forward and
  down, the other hand in a two-finger sword mudra at the chest; 4 frames of
  a gentle breathing loop (chest rises, ribbon, hair and sleeves sway).
- Row 2 – run: a 4-frame light, graceful running cycle (contact, passing,
  contact with the other leg, passing), body leaning forward, sword held back
  low behind her, sleeves, hair and ribbon flowing behind.
- Row 3 – attack: a 4-frame ranged sword strike: draw the sword back beside
  the head with the two-finger mudra pointing forward, step in, full straight
  forward thrust with the arm and sword level and fully extended toward the
  target, recovery back to stance.

Transparent background, no text, no letters, no numbers, no frame borders, no
grid lines.
```

## Huyền Thổ Quán – nam — lưu thành `hero_tho_m.png`

Gửi kèm **2 ảnh**: `art_in/hero_hoa_m.png` (sheet nam đã đạt, để giữ nét vẽ và
cỡ) và `art_in/sect_tho_m.png` (chân dung, để lấy trang phục).

Phái này đánh xa bằng phi kiếm (đạo sĩ điều khiển kiếm bay): game tự vẽ phần
bay ra, nên sprite **chỉ vẽ động tác bắt kiếm quyết phóng kiếm**, không vẽ kiếm
bay, vòng sáng hay bùa. Đòn đánh khác phái Thủy: chủ yếu là **tay bắt quyết chỉ
tới**, kiếm cầm ở tay kia.

```
Create a 2D game sprite sheet of ONE character. Match the art style, outline,
chibi proportions, figure size and layout of the attached sprite sheet
EXACTLY, but the character is the one from the attached portrait: a young
male Taoist swordsman of an earth sect — long dark brown hair, the top tied
in a bun with a gold yin-yang hair crown and a gold hairpin, a golden-yellow
ribbon fluttering behind, calm confident face; flowing golden-yellow Taoist
robe with wide sleeves, navy-blue borders, cream cloud patterns, a yin-yang
symbol and trigram marks on the shoulder, white under-robe panels, navy and
gold sash with a gold star buckle, a gold gourd and a yin-yang medallion on a
bead string with a yellow tassel; loose dark navy trousers, navy boots with
gold wraps and yin-yang discs. He holds a straight double-edged jian sword
with a pale gold-white blade and an ornate gold crossguard with a blue gem.

STYLE: polished painted mobile-RPG chibi, about 3 heads tall (big head, small
body), same as the attached sheet; thick dark brown outline, glossy rich
colours, soft shading, lit from the top left.

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; nothing touches
or overlaps; no shadows on the ground, no flying swords, no talismans, no
golden rings, no glow, haze or aura, no effects that join two figures.
- Row 1 – idle: calm upright Taoist stance, sword held low pointing down and
  forward, the other hand raised in a two-finger sword mudra in front of the
  chest; 4 frames of a gentle breathing loop (chest rises, ribbon, hair and
  sleeves sway).
- Row 2 – run: a 4-frame running cycle (contact, passing, contact with the
  other leg, passing), body leaning forward, sword held back low behind him,
  sleeves and ribbon flowing behind.
- Row 3 – attack: a 4-frame flying-sword cast: sword hand pulled back to the
  hip, two-finger mudra raised up beside the forehead, then the mudra arm
  sweeps forward and points straight ahead at the target, fully extended,
  sleeve flaring, then recovery back to stance.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

## Huyền Thổ Quán – nữ — lưu thành `hero_tho_f.png`

Gửi kèm **2 ảnh**: `art_in/hero_tho_m.png` (sheet nam cùng phái đã đạt, để giữ
nét vẽ, cỡ và động tác bắt kiếm quyết) và `art_in/sect_tho_f.png` (chân dung, để
lấy trang phục).

```
Create a 2D game sprite sheet of ONE character. Match the art style, outline,
chibi proportions, figure size, layout and sword-mudra poses of the attached
male sprite sheet EXACTLY, but the character is the female version from the
attached portrait: a young female Taoist swordswoman of an earth sect, warm
smile; long dark brown hair, the top tied in a high bun with a gold yin-yang
hair crown, a gold hairpin, a white flower and a gold beaded tassel, a
golden-yellow ribbon fluttering behind, long loose locks flowing down her
back, small gold earrings; flowing golden-yellow Taoist robe with wide
sleeves, navy-blue borders, cream cloud patterns, a yin-yang symbol and
trigram marks on the shoulder, white under-robe layers, navy and gold sash
with a gold star buckle, a yin-yang medallion on a bead string with big
yellow tassels; tall navy boots with gold cross-wraps and yin-yang discs. She
holds a straight double-edged jian sword with a pale gold-white blade and an
ornate gold crossguard with a blue gem.

STYLE: polished painted mobile-RPG chibi, about 3 heads tall (big head, small
body), same as the attached sheet; thick dark brown outline, glossy rich
colours, soft shading, lit from the top left.

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; nothing touches
or overlaps; no shadows on the ground, no flying swords, no talismans, no
golden rings, no glow, haze or aura, no effects that join two figures.
- Row 1 – idle: calm upright Taoist stance, sword held low pointing down and
  forward, the other hand raised in a two-finger sword mudra in front of the
  chest; 4 frames of a gentle breathing loop (chest rises, ribbon, hair and
  sleeves sway).
- Row 2 – run: a 4-frame running cycle (contact, passing, contact with the
  other leg, passing), body leaning forward, sword held back low behind her,
  sleeves, hair and ribbon flowing behind.
- Row 3 – attack: a 4-frame flying-sword cast: sword hand pulled back to the
  hip, two-finger mudra raised up beside the forehead, then the mudra arm
  sweeps forward and points straight ahead at the target, fully extended,
  sleeve flaring, then recovery back to stance.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

## Tư thế cưỡi thú

Mỗi phái/giới tính thêm **một ảnh** `hero_<phái>_<m|f>_ride.png`: 2 hàng × 4 hình,
nhân vật **ngồi trên một con thú vô hình** (không vẽ thú, không vẽ yên). Game vẽ
thú cưỡi bằng code rồi đặt người ngồi lên, nên một sheet dùng cho mọi loại thú
(ngựa, hổ, hươu, lạc đà, hạc). Riêng Phi Kiếm vẫn dùng tư thế đứng.

| Hàng | Động tác | Game dùng khi |
|---|---|---|
| 1 | Ngồi (ride) | cưỡi thú, đứng yên hoặc đang chạy |
| 2 | Đánh khi ngồi (rideAttack) | mỗi đòn đánh khi đang cưỡi |

### Liệt Hỏa Bang – nam — lưu thành `hero_hoa_m_ride.png`

Gửi kèm `art_in/hero_hoa_m.png` (sheet đứng đã đạt của chính nhân vật này).

```
Using the attached sprite sheet, draw the SAME character (same face, outfit,
colours, headband, saber, art style, outline and chibi proportions, same
figure scale) in a new 2D sprite sheet where he is RIDING: seated astride an
INVISIBLE mount. Do NOT draw any horse, animal, saddle or seat — only the
rider, posed as if sitting on a horse's back: thighs horizontal and apart,
the near leg bent down with the foot hanging below the hips as if in a
stirrup, the far leg mostly hidden, back upright.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale,
strict SIDE VIEW FACING RIGHT in every pose, the hips at the same height in
every pose of a row. Wide empty space between every figure; nothing touches
or overlaps; no shadows, no ground, no glow or effects.
- Row 1 – riding: 4 frames of a gentle riding bob (body rises and settles,
  headband tails and robe sway), saber held low at his side.
- Row 2 – riding attack: a 4-frame saber slash from the saddle, upper body
  only (legs stay seated): wind-up with the saber raised behind the head,
  mid-swing, full forward horizontal slash with the arm extended, recovery.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

Phái khác: gửi kèm sheet đứng tương ứng, đổi "he/his" thành "she/her" cho bản
nữ, và đổi đòn ở hàng 2 theo vũ khí: Kim "a staff strike swung down from the
saddle", Mộc "a dart throw from the saddle, no flying darts drawn", Thủy "a
straight forward sword thrust from the saddle, the other hand in a two-finger
sword mudra", Thổ "the two-finger sword mudra raised by the forehead then
pointed straight ahead, sword held low".

## Bộ Hoàng Kim (mặc đủ 7/7 món)

Mỗi phái/giới tính thêm 2 ảnh: `hero_<phái>_<m|f>_gold.png` (đứng, 3 hàng như sheet
thường) và `hero_<phái>_<m|f>_gold_ride.png` (cưỡi, 2 hàng). Game đổi sang sheet
này khi nhân vật mặc đủ 7 món của một bộ Hoàng Kim và không mặc ngoại trang.
Thiếu sheet nào thì dùng sheet thường thay.

| Phái | Bộ | Gợi ý tạo hình |
|---|---|---|
| Hỏa | Liệt Diệm Phần Thiên | giáp vàng khắc lửa đỏ, giáp vai đầu phượng, đao vàng lưỡi lửa |
| Kim | Kim Cang Hộ Pháp | cà sa vàng kim, giáp vai la hán, vòng hào quang nhỏ sau đầu, gậy vàng |
| Mộc | Vạn Độc Thiên Thù | giáp lưới vàng ánh lục, giáp vai hình nhện, mặt nạ vàng, phi tiêu vàng |
| Thủy | Bích Hải Triều Âm | giáp vảy vàng viền ngọc lam, giáp vai hình sóng, kiếm vàng ngọc |
| Thổ | Hậu Thổ Trấn Nhạc | đạo bào vàng kim, giáp vai núi, mão vàng âm dương lớn, kiếm vàng |

### Liệt Hỏa Bang – nam – Hoàng Kim — lưu thành `hero_hoa_m_gold.png`

Gửi kèm `art_in/hero_hoa_m.png` (sheet đứng đã đạt).

```
Using the attached sprite sheet, draw the SAME character (same face, hair
in a topknot, orange-gold headband with fluttering tails, art style, outline
and chibi proportions, same figure scale) and the SAME 12 poses in the SAME
layout, but now wearing his legendary golden armour set "Blazing Heaven":
ornate polished gold lamellar armour over his red robe, engraved with red
flame patterns; big gold shoulder guards shaped like phoenix heads; gold
bracers and gold greaves with ruby studs; a red and gold sash with a gold
phoenix buckle; a short flowing crimson cape with gold flame trim; his
curved saber is now a golden dao with a flame-shaped blade edge and a ruby
in the guard. It must read clearly as rich, high-level gold armour at small
size, but he stays agile (no bulky full plate, face fully visible, no
helmet covering the face).

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; nothing touches
or overlaps; no shadows on the ground, no fire effects, no glow or aura, no
effects that join two figures.
- Row 1 – idle: standing ready, saber held low; 4 frames of a gentle
  breathing loop (chest rises, headband tails and cape sway).
- Row 2 – run: a 4-frame running cycle (contact, passing, contact with the
  other leg, passing), body leaning forward, saber trailing behind, cape
  flowing.
- Row 3 – attack: a 4-frame forward saber slash: wind-up with the saber
  raised behind the head, mid-swing, full horizontal slash forward with arm
  extended, recovery.

Fully transparent background with NO white haze, mist or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Liệt Hỏa Bang – nam – Hoàng Kim cưỡi — lưu thành `hero_hoa_m_gold_ride.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_hoa_m_gold.png` (bộ giáp) rồi
`art_in/hero_hoa_m_ride.png` (tư thế ngồi).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same face, hair, headband, golden "Blazing Heaven" armour with phoenix
shoulder guards, crimson cape with gold flame trim, golden flame-edged dao,
art style, outline and chibi proportions, same figure scale), copying the
seated poses and the layout of the SECOND sheet exactly: he is RIDING,
seated astride an INVISIBLE mount. Do NOT draw any horse, animal, saddle or
seat — only the rider, posed as if sitting on a horse's back: thighs
horizontal and apart, the near leg bent down with the foot hanging below the
hips as if in a stirrup, the far leg mostly hidden, back upright.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale,
strict SIDE VIEW FACING RIGHT in every pose, the hips at the same height in
every pose of a row. Wide empty space between every figure; nothing touches
or overlaps; no shadows, no ground, no fire effects, no glow or aura.
- Row 1 – riding: 4 frames of a gentle riding bob (body rises and settles,
  headband tails and cape sway), the golden dao held low at his side.
- Row 2 – riding attack: a 4-frame dao slash from the saddle, upper body
  only (legs stay seated): wind-up with the dao raised behind the head,
  mid-swing, full forward horizontal slash with the arm extended, recovery.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Liệt Hỏa Bang – nữ – Hoàng Kim — lưu thành `hero_hoa_f_gold.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_hoa_f.png` (nhân vật) rồi
`art_in/hero_hoa_m_gold.png` (bộ giáp nam đã đạt, để lấy kiểu giáp).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same face, long black hair in a high bun with the red flower ornament,
orange-red headband with fluttering tails, art style, outline and chibi
proportions, same figure scale) and the SAME 12 poses in the SAME layout, but
now wearing the female version of the legendary golden armour set "Blazing
Heaven" shown on the SECOND sheet: ornate polished gold lamellar armour over
her red robe, engraved with red flame patterns, shaped slimmer and more
graceful; gold shoulder guards shaped like small phoenix heads; gold bracers
and gold greaves with ruby studs; a red and gold sash with a gold phoenix
buckle; a short flowing crimson cape with gold flame trim; her saber is now a
golden dao with a flame-shaped blade edge and a ruby in the guard. It must
read clearly as rich, high-level gold armour at small size, but she stays
agile (no bulky full plate, face fully visible, no helmet).

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; nothing touches
or overlaps; no shadows on the ground, no fire effects, no glow or aura, no
effects that join two figures.
- Row 1 – idle: standing ready, saber held low; 4 frames of a gentle
  breathing loop (chest rises, hair, headband tails and cape sway).
- Row 2 – run: a 4-frame running cycle (contact, passing, contact with the
  other leg, passing), body leaning forward, saber trailing behind, cape
  flowing.
- Row 3 – attack: a 4-frame forward saber slash: wind-up with the saber
  raised behind the head, mid-swing, full horizontal slash forward with arm
  extended, recovery.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Liệt Hỏa Bang – nữ – Hoàng Kim cưỡi — lưu thành `hero_hoa_f_gold_ride.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_hoa_f_gold.png` (bộ giáp) rồi
`art_in/hero_hoa_f_ride.png` (tư thế ngồi).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same face, long dark hair in a high bun with the red flower ornament,
orange-red headband with fluttering tails, golden "Blazing Heaven" armour
with small phoenix shoulder guards, crimson cape with gold flame trim, golden
flame-edged dao, art style, outline and chibi proportions, same figure
scale), copying the seated poses and the layout of the SECOND sheet exactly:
she is RIDING, seated astride an INVISIBLE mount. Do NOT draw any horse,
animal, saddle or seat — only the rider, posed as if sitting on a horse's
back: thighs horizontal and apart, the near leg bent down with the foot
hanging below the hips as if in a stirrup, the far leg mostly hidden, back
upright.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale,
strict SIDE VIEW FACING RIGHT in every pose, the hips at the same height in
every pose of a row. Wide empty space between every figure; nothing touches
or overlaps; no shadows, no ground, no fire effects, no glow or aura.
- Row 1 – riding: 4 frames of a gentle riding bob (body rises and settles,
  hair, headband tails and cape sway), the golden dao held low at her side.
- Row 2 – riding attack: a 4-frame dao slash from the saddle, upper body
  only (legs stay seated): wind-up with the dao raised behind the head,
  mid-swing, full forward horizontal slash with the arm extended, recovery.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Kim Cang Tự – nam – Hoàng Kim — lưu thành `hero_kim_m_gold.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_kim_m.png` (nhân vật) rồi
`art_in/hero_hoa_m_gold.png` (để lấy mức độ lộng lẫy của giáp vàng). Gậy vẫn
phải cầm chéo thấp ở hàng đứng.

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same bald young warrior monk, same face, big string of dark prayer beads,
art style, outline and chibi proportions, same figure scale) and the SAME 12
poses in the SAME layout, now wearing his legendary golden set "Vajra
Guardian", as rich and ornate as the golden armour on the SECOND sheet (use
the second sheet only for the level of gold detail, not for the character
or poses): a radiant gold and saffron kasaya robe with embossed gold lotus
and cloud patterns over a red under-robe; gold shoulder guards shaped like
fierce arhat guardian faces; a gold chest plate with a lotus
emblem and ruby studs; gold bracers and gold shin guards over the leg wraps;
a red and gold sash with a gold lotus buckle; a small solid gold halo ring
behind his head (a flat gold ring drawn as an object, NOT a glow); his staff
is now an all-gold khakkhara staff with an ornate ringed head (gold rings
hanging from it) and a gold cap on the bottom end. It must read clearly as
rich, high-level gold gear at small size, but he stays agile (no bulky full
plate, face fully visible, no helmet).

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; the staff of one
figure must never reach or overlap the next figure; nothing touches; no
shadows on the ground, no glow or aura, no effects that join two figures.
- Row 1 – idle: standing ready in a low stance, staff held diagonally across
  the body pointing forward and down, the staff top NOT higher than his head;
  4 frames of a gentle breathing loop (chest rises, sash and robe sway).
- Row 2 – run: a 4-frame running cycle (contact, passing, contact with the
  other leg, passing), body leaning forward, staff held level at hip height
  pointing back, robe flowing behind.
- Row 3 – attack: a 4-frame forward staff strike: wind-up with the staff
  raised high behind him in both hands, swinging over, full forward strike
  with the staff head down in front at waist height and the gold rings
  flying, recovery back to stance.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Kim Cang Tự – nam – Hoàng Kim cưỡi — lưu thành `hero_kim_m_gold_ride.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_kim_m_gold.png` (bộ giáp) rồi
`art_in/hero_kim_m_ride.png` (tư thế ngồi).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same bald young warrior monk, same face, prayer beads, golden "Vajra
Guardian" kasaya with arhat-face shoulder guards, small solid gold halo ring
behind his head, all-gold ringed khakkhara staff, art style, outline and
chibi proportions, same figure scale), copying the seated poses and the
layout of the SECOND sheet exactly: he is RIDING, seated astride an
INVISIBLE mount. Do NOT draw any horse, animal, saddle or seat — only the
rider, posed as if sitting on a horse's back: thighs horizontal and apart,
the near leg bent down with the foot hanging below the hips as if in a
stirrup, the far leg mostly hidden, back upright.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale,
strict SIDE VIEW FACING RIGHT in every pose, the hips at the same height in
every pose of a row. Wide empty space between every figure; the staff of one
figure must never reach the next; nothing touches or overlaps; no shadows,
no ground, no glow or aura.
- Row 1 – riding: 4 frames of a gentle riding bob (body rises and settles,
  sash and robe sway), the staff held low and diagonal, its top NOT higher
  than his head.
- Row 2 – riding attack: a 4-frame staff strike swung down from the saddle,
  upper body only (legs stay seated): wind-up with the staff raised behind
  him, swinging over, full forward strike with the staff head down in front,
  recovery.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Kim Cang Tự – nữ – Hoàng Kim — lưu thành `hero_kim_f_gold.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_kim_f.png` (nhân vật) rồi
`art_in/hero_kim_m_gold.png` (bộ Hoàng Kim nam đã đạt, để lấy kiểu giáp).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young warrior nun, same calm face, soft grey nun's cap with its two
long ties fluttering behind, prayer beads, art style, outline and chibi
proportions, same figure scale) and the SAME 12 poses in the SAME layout,
now wearing the female version of the legendary golden set "Vajra Guardian"
shown on the SECOND sheet: a radiant gold and saffron kasaya robe with
embossed gold lotus and cloud patterns over a red under-robe, shaped slimmer
and more graceful; gold shoulder guards shaped like small serene guardian
faces; a gold chest plate with a lotus emblem and ruby studs; gold bracers
and gold shin guards over the leg wraps; a red and gold sash with a gold
lotus buckle; a small solid gold halo ring behind her head (a flat gold ring
drawn as an object, NOT a glow); her staff is now an all-gold khakkhara staff
with an ornate ringed head (gold rings hanging from it) and a gold cap on the
bottom end. It must read clearly as rich, high-level gold gear at small size,
but she stays agile (no bulky full plate, face fully visible, no helmet).

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; the staff of one
figure must never reach or overlap the next figure; nothing touches; no
shadows on the ground, no glow or aura, no effects that join two figures.
- Row 1 – idle: standing ready in a low stance, staff held diagonally across
  the body pointing forward and down, the staff top NOT higher than her head;
  4 frames of a gentle breathing loop (chest rises, cap ties and robe sway).
- Row 2 – run: a 4-frame running cycle (contact, passing, contact with the
  other leg, passing), body leaning forward, staff held level at hip height,
  cap ties and robe flowing behind.
- Row 3 – attack: a 4-frame forward staff strike: wind-up with the staff
  raised high behind her in both hands, swinging over, full forward strike
  with the staff head down in front at waist height and the gold rings
  flying, recovery back to stance.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Kim Cang Tự – nữ – Hoàng Kim cưỡi — lưu thành `hero_kim_f_gold_ride.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_kim_f_gold.png` (bộ giáp) rồi
`art_in/hero_kim_f_ride.png` (tư thế ngồi).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young warrior nun, same face, soft grey nun's cap with its two long
ties, prayer beads, golden "Vajra Guardian" kasaya with guardian-face
shoulder guards, small solid gold halo ring behind her head, all-gold ringed
khakkhara staff, art style, outline and chibi proportions, same figure
scale), copying the seated poses and the layout of the SECOND sheet exactly:
she is RIDING, seated astride an INVISIBLE mount. Do NOT draw any horse,
animal, saddle or seat — only the rider, posed as if sitting on a horse's
back: thighs horizontal and apart, the near leg bent down with the foot
hanging below the hips as if in a stirrup, the far leg mostly hidden, back
upright.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale,
strict SIDE VIEW FACING RIGHT in every pose, the hips at the same height in
every pose of a row. Wide empty space between every figure; the staff of one
figure must never reach the next; nothing touches or overlaps; no shadows,
no ground, no glow or aura.
- Row 1 – riding: 4 frames of a gentle riding bob (body rises and settles,
  cap ties, sash and robe sway), the staff held low and diagonal, its top NOT
  higher than her head.
- Row 2 – riding attack: a 4-frame staff strike swung down from the saddle,
  upper body only (legs stay seated): wind-up with the staff raised behind
  her, swinging over, full forward strike with the staff head down in front,
  recovery.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Bách Độc Môn – nam – Hoàng Kim — lưu thành `hero_moc_m_gold.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_moc_m.png` (nhân vật) rồi
`art_in/hero_hoa_m_gold.png` (để lấy mức độ lộng lẫy của giáp vàng). Vẫn chỉ
vẽ động tác ném, không vẽ phi tiêu bay.

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young poison-sect assassin, same sharp eyes, black hair in a high
topknot with the purple ribbon, art style, outline and chibi proportions,
same figure scale) and the SAME 12 poses in the SAME layout, now wearing his
legendary golden set "Myriad Venom Spider", as rich and ornate as the golden
armour on the SECOND sheet (use the second sheet only for the level of gold
detail, not for the character or poses): fine gold mesh-and-plate armour
with a faint green sheen over his dark green robe with purple trim; gold
shoulder guards shaped like crouching spiders with small emerald eyes; a
sleek gold half-mask over the nose and mouth in place of the cloth mask;
gold bracers and gold greaves with emerald studs; a dark purple and gold
sash with a gold spider buckle, a small gold-capped green poison flask at
the hip; his darts are now slim gold darts with emerald-green tips, held as
a fan of 3 in his throwing hand. It must read clearly as rich, high-level
gold gear at small size, but he stays light and agile (no bulky full plate,
eyes fully visible, no helmet).

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; nothing touches
or overlaps; no shadows on the ground, no poison smoke, no glow or aura, no
flying darts, no effects that join two figures.
- Row 1 – idle: light crouched ready stance, darts held at chest height in
  the front hand, other hand low; 4 frames of a gentle breathing loop (chest
  rises, ribbon and robe sway).
- Row 2 – run: a 4-frame light, sneaky running cycle (contact, passing,
  contact with the other leg, passing), body leaning low and forward, darts
  held back by the hip, robe and ribbon flowing behind.
- Row 3 – attack: a 4-frame dart throw: wind-up with the throwing arm drawn
  back past the ear, step forward, arm whipping forward fully extended with
  the hand open just after release (darts already gone from the hand),
  recovery with a fresh fan of darts back in the hand.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Bách Độc Môn – nam – Hoàng Kim cưỡi — lưu thành `hero_moc_m_gold_ride.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_moc_m_gold.png` (bộ giáp) rồi
`art_in/hero_moc_m_ride.png` (tư thế ngồi).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young poison-sect assassin, same eyes, hair in a high topknot with the
purple ribbon, gold half-mask, golden "Myriad Venom Spider" armour with
spider shoulder guards over the mauve robe, slim gold darts with green tips,
art style, outline and chibi proportions, same figure scale), copying the
seated poses and the layout of the SECOND sheet exactly: he is RIDING,
seated astride an INVISIBLE mount. Do NOT draw any horse, animal, saddle or
seat — only the rider, posed as if sitting on a horse's back: thighs
horizontal and apart, the near leg bent down with the foot hanging below the
hips as if in a stirrup, the far leg mostly hidden, back upright.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale,
strict SIDE VIEW FACING RIGHT in every pose, the hips at the same height in
every pose of a row. Wide empty space between every figure; nothing touches
or overlaps; no shadows, no ground, no poison smoke, no glow or aura, no
flying darts.
- Row 1 – riding: 4 frames of a gentle riding bob (body rises and settles,
  ribbon and robe sway), a fan of darts held low in the front hand.
- Row 2 – riding attack: a 4-frame dart throw from the saddle, upper body
  only (legs stay seated): wind-up with the throwing arm drawn back past the
  ear, arm whipping forward, arm fully extended with the hand open just after
  release (darts already gone), recovery with fresh darts in the hand.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Bách Độc Môn – nữ – Hoàng Kim — lưu thành `hero_moc_f_gold.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_moc_f.png` (nhân vật) rồi
`art_in/hero_moc_m_gold.png` (bộ Hoàng Kim nam đã đạt, để lấy kiểu giáp).
Bản nữ vẫn không che mặt.

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young female poison-sect assassin, same sly smile and NO face mask,
long dark brown hair in a high bun with the purple flower and the purple
ribbon, art style, outline and chibi proportions, same figure scale) and the
SAME 12 poses in the SAME layout, now wearing the female version of the
legendary golden set "Myriad Venom Spider" shown on the SECOND sheet: fine
gold mesh-and-plate armour with a faint green sheen over a mauve robe with
gold patterns, shaped slimmer and more graceful; gold shoulder guards shaped
like small crouching spiders with emerald eyes; a delicate gold spider
hairpin in her bun; gold bracers and gold greaves with emerald studs; a
dark purple and gold sash with a gold spider buckle, a small gold-capped
green poison flask at the hip; her darts are now slim gold darts with
emerald-green tips, held as a fan of 3 in her throwing hand. It must read
clearly as rich, high-level gold gear at small size, but she stays light and
agile (no bulky full plate, face fully visible, no mask, no helmet).

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; nothing touches
or overlaps; no shadows on the ground, no poison smoke, no glow or aura, no
flying darts, no effects that join two figures.
- Row 1 – idle: light crouched ready stance, darts held at chest height in
  the front hand, other hand low; 4 frames of a gentle breathing loop (chest
  rises, hair, ribbon and robe sway).
- Row 2 – run: a 4-frame light, sneaky running cycle (contact, passing,
  contact with the other leg, passing), body leaning low and forward, darts
  held back by the hip, hair, robe and ribbon flowing behind.
- Row 3 – attack: a 4-frame dart throw: wind-up with the throwing arm drawn
  back past the ear, step forward, arm whipping forward fully extended with
  the hand open just after release (darts already gone from the hand),
  recovery with a fresh fan of darts back in the hand.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Bách Độc Môn – nữ – Hoàng Kim cưỡi — lưu thành `hero_moc_f_gold_ride.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_moc_f_gold.png` (bộ giáp) rồi
`art_in/hero_moc_f_ride.png` (tư thế ngồi).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young female poison-sect assassin, same smile and NO face mask, long
dark brown hair in a high bun with the purple flower, gold spider hairpin and
purple ribbon, golden "Myriad Venom Spider" armour with small spider shoulder
guards over the mauve robe, slim gold darts with green tips, art style,
outline and chibi proportions, same figure scale), copying the seated poses
and the layout of the SECOND sheet exactly: she is RIDING, seated astride an
INVISIBLE mount. Do NOT draw any horse, animal, saddle or seat — only the
rider, posed as if sitting on a horse's back: thighs horizontal and apart,
the near leg bent down with the foot hanging below the hips as if in a
stirrup, the far leg mostly hidden, back upright.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale,
strict SIDE VIEW FACING RIGHT in every pose, the hips at the same height in
every pose of a row. Wide empty space between every figure; nothing touches
or overlaps; no shadows, no ground, no poison smoke, no glow or aura, no
flying darts.
- Row 1 – riding: 4 frames of a gentle riding bob (body rises and settles,
  hair, ribbon and robe sway), a fan of darts held low in the front hand.
- Row 2 – riding attack: a 4-frame dart throw from the saddle, upper body
  only (legs stay seated): wind-up with the throwing arm drawn back past the
  ear, arm whipping forward, arm fully extended with the hand open just after
  release (darts already gone), recovery with fresh darts in the hand.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Bích Thủy Am – nam – Hoàng Kim — lưu thành `hero_thuy_m_gold.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_thuy_m.png` (nhân vật) rồi
`art_in/hero_hoa_m_gold.png` (để lấy mức độ lộng lẫy của giáp vàng). Vẫn
không vẽ nước, băng hay luồng kiếm khí. Áo vải bên trong giữ màu trắng để
ngoại trang đổi màu được; lưỡi kiếm thành vàng để không bị đổi màu theo áo.

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young elegant swordsman, same calm noble face, long black hair in a
high topknot with the light-blue ribbon, art style, outline and chibi
proportions, same figure scale) and the SAME 12 poses in the SAME layout,
now wearing his legendary golden set "Azure Tide", as rich and ornate as the
golden armour on the SECOND sheet (use the second sheet only for the level
of gold detail, not for the character or poses): polished gold fish-scale
armour trimmed with turquoise jade over his flowing WHITE robe with wide
sleeves (the robe stays white); gold shoulder guards shaped like curling
ocean waves set with turquoise gems; a gold crown pin with a turquoise gem
in his topknot; gold bracers and gold greaves with turquoise studs; a navy
and gold sash with a gold wave buckle and a jade pendant with light-blue
tassels; his jian sword now has a GOLD blade with an engraved wave pattern,
an ornate gold crossguard with a turquoise gem and a light-blue tassel. It
must read clearly as rich, high-level gold armour at small size, but he
stays graceful (no bulky full plate, face fully visible, no helmet).

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure; nothing touches
or overlaps; no shadows on the ground, no water splashes, no ice crystals, no
glow or aura, no sword-energy trails, no effects that join two figures.
- Row 1 – idle: graceful ready stance, sword held low pointing forward and
  down, the other hand in a two-finger sword mudra at the chest; 4 frames of
  a gentle breathing loop (chest rises, ribbon, hair and sleeves sway).
- Row 2 – run: a 4-frame light, graceful running cycle (contact, passing,
  contact with the other leg, passing), body leaning forward, sword held back
  low behind him, sleeves and ribbon flowing behind.
- Row 3 – attack: a 4-frame ranged sword strike: draw the sword back beside
  the head with the two-finger mudra pointing forward, step in, full straight
  forward thrust with the arm and sword level and fully extended toward the
  target, recovery back to stance.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Bích Thủy Am – nam – Hoàng Kim cưỡi — lưu thành `hero_thuy_m_gold_ride.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_thuy_m_gold.png` (bộ giáp) rồi
`art_in/hero_thuy_m_ride.png` (tư thế ngồi).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young elegant swordsman, same face, long black hair in a high topknot
with the gold crown pin and light-blue ribbon, golden "Azure Tide" fish-scale
armour with wave shoulder guards over the flowing WHITE robe, gold-bladed
jian sword, art style, outline and chibi proportions, same figure scale),
copying the seated poses and the layout of the SECOND sheet exactly: he is
RIDING, seated astride an INVISIBLE mount. Do NOT draw any horse, animal,
saddle or seat — only the rider, posed as if sitting on a horse's back:
thighs horizontal and apart, the near leg bent down with the foot hanging
below the hips as if in a stirrup, the far leg mostly hidden, back upright.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale,
strict SIDE VIEW FACING RIGHT in every pose, the hips at the same height in
every pose of a row. Wide empty space between every figure; nothing touches
or overlaps; no shadows, no ground, no water, no ice, no glow or aura, no
sword-energy trails.
- Row 1 – riding: 4 frames of a gentle riding bob (body rises and settles,
  ribbon, hair and sleeves sway), the sword held low at his side.
- Row 2 – riding attack: a 4-frame straight forward sword thrust from the
  saddle, the other hand in a two-finger sword mudra, upper body only (legs
  stay seated): sword drawn back beside the head, the shoulder pushing
  forward, full level thrust with the arm extended, recovery.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Bích Thủy Am – nữ – Hoàng Kim — lưu thành `hero_thuy_f_gold.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_thuy_f.png` (nhân vật) rồi
`art_in/hero_thuy_m_gold.png` (bộ Hoàng Kim nam đã đạt, để lấy kiểu giáp).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young elegant swordswoman, same gentle smile, long dark brown hair in a
high bun with the pale blue flower and the light-blue ribbon, art style,
outline and chibi proportions, same figure scale) and the SAME 12 poses in
the SAME layout, now wearing the female version of the legendary golden set
"Azure Tide" shown on the SECOND sheet: polished gold fish-scale armour
trimmed with turquoise jade over her flowing WHITE robe with wide sleeves
(the robe stays white), shaped slimmer and more graceful; gold shoulder
guards shaped like small curling waves set with turquoise gems; a gold
hairpin with a turquoise gem in her bun; gold bracers and gold greaves with
turquoise studs; a navy and gold sash with a gold wave buckle and a jade
pendant with light-blue tassels; her jian sword now has a GOLD blade with an
engraved wave pattern, an ornate gold crossguard with a turquoise gem and a
light-blue tassel. It must read clearly as rich, high-level gold armour at
small size, but she stays graceful (no bulky full plate, face fully visible,
no helmet).

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure — keep the sword
tip of one figure far from the next figure; nothing touches or overlaps; no
shadows on the ground, no water splashes, no ice crystals, no glow or aura,
no sword-energy trails, no effects that join two figures.
- Row 1 – idle: graceful ready stance, sword held low pointing forward and
  down, the other hand in a two-finger sword mudra at the chest; 4 frames of
  a gentle breathing loop (chest rises, ribbon, hair and sleeves sway).
- Row 2 – run: a 4-frame light, graceful running cycle (contact, passing,
  contact with the other leg, passing), body leaning forward, sword held back
  low behind her, sleeves and ribbon flowing behind.
- Row 3 – attack: a 4-frame ranged sword strike: draw the sword back beside
  the head with the two-finger mudra pointing forward, step in, full straight
  forward thrust with the arm and sword level and fully extended toward the
  target, recovery back to stance.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Bích Thủy Am – nữ – Hoàng Kim cưỡi — lưu thành `hero_thuy_f_gold_ride.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_thuy_f_gold.png` (bộ giáp) rồi
`art_in/hero_thuy_f_ride.png` (tư thế ngồi).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young elegant swordswoman, same face, long dark brown hair in a high
bun with the pale blue flower, gold hairpin and light-blue ribbon, golden
"Azure Tide" fish-scale armour with small wave shoulder guards over the
flowing WHITE robe, gold-bladed jian sword, art style, outline and chibi
proportions, same figure scale), copying the seated poses and the layout of
the SECOND sheet exactly: she is RIDING, seated astride an INVISIBLE mount.
Do NOT draw any horse, animal, saddle or seat — only the rider, posed as if
sitting on a horse's back: thighs horizontal and apart, the near leg bent
down with the foot hanging below the hips as if in a stirrup, the far leg
mostly hidden, back upright.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale,
strict SIDE VIEW FACING RIGHT in every pose, the hips at the same height in
every pose of a row. Wide empty space between every figure — keep the sword
tip of one figure far from the next figure; nothing touches or overlaps; no
shadows, no ground, no water, no ice, no glow or aura, no sword-energy
trails.
- Row 1 – riding: 4 frames of a gentle riding bob (body rises and settles,
  ribbon, hair and sleeves sway), the sword held low at her side.
- Row 2 – riding attack: a 4-frame straight forward sword thrust from the
  saddle, the other hand in a two-finger sword mudra, upper body only (legs
  stay seated): sword drawn back beside the head, the shoulder pushing
  forward, full level thrust with the arm extended, recovery.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Huyền Thổ Quán – nam – Hoàng Kim — lưu thành `hero_tho_m_gold.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_tho_m.png` (nhân vật) rồi
`art_in/hero_hoa_m_gold.png` (để lấy mức độ lộng lẫy của giáp vàng). Áo vải bên
trong đổi sang **xanh navy** (màu viền áo của phái) để tách khỏi giáp vàng, nhờ
đó ngoại trang đổi màu được phần vải mà giáp giữ nguyên.

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young Taoist swordsman, same calm confident face, long dark brown hair
with the top in a bun and the golden-yellow ribbon, art style, outline and
chibi proportions, same figure scale) and the SAME 12 poses in the SAME
layout, now wearing his legendary golden set "Mountain-Sealing Earth", as
rich and ornate as the golden armour on the SECOND sheet (use the second
sheet only for the level of gold detail, not for the character or poses):
his Taoist robe is now DEEP NAVY-BLUE cloth with wide sleeves and white
under-robe panels (the cloth must be clearly navy blue, not yellow), worn
under polished gold plate armour engraved with trigram and mountain
patterns; gold shoulder guards shaped like stacked mountain peaks with amber
gems; a large ornate gold yin-yang hair crown; gold bracers and gold greaves
with amber studs; a navy and gold sash with a gold yin-yang buckle and a
gold gourd; his jian sword now has a GOLD blade engraved with trigrams, an
ornate gold crossguard with an amber gem. It must read clearly as rich,
high-level gold armour at small size, but he stays graceful (no bulky full
plate, face fully visible, no helmet).

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure — keep the sword
tip of one figure far from the next figure; nothing touches or overlaps; no
shadows on the ground, no flying swords, no talismans, no golden rings, no
glow, haze or aura, no effects that join two figures.
- Row 1 – idle: calm upright Taoist stance, sword held low pointing down and
  forward, the other hand raised in a two-finger sword mudra in front of the
  chest; 4 frames of a gentle breathing loop (chest rises, ribbon, hair and
  sleeves sway).
- Row 2 – run: a 4-frame running cycle (contact, passing, contact with the
  other leg, passing), body leaning forward, sword held back low behind him,
  sleeves and ribbon flowing behind.
- Row 3 – attack: a 4-frame flying-sword cast: sword hand pulled back to the
  hip, two-finger mudra raised up beside the forehead, then the mudra arm
  sweeps forward and points straight ahead at the target, fully extended,
  sleeve flaring, then recovery back to stance.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Huyền Thổ Quán – nam – Hoàng Kim cưỡi — lưu thành `hero_tho_m_gold_ride.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_tho_m_gold.png` (bộ giáp) rồi
`art_in/hero_tho_m_ride.png` (tư thế ngồi).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young Taoist swordsman, same face, long dark brown hair with the top in
a bun under the large gold yin-yang crown, golden-yellow ribbon, DEEP
NAVY-BLUE robe with white under-panels under the golden "Mountain-Sealing
Earth" armour with mountain-peak shoulder guards, gold-bladed jian sword,
art style, outline and chibi proportions, same figure scale), copying the
seated poses and the layout of the SECOND sheet exactly: he is RIDING,
seated astride an INVISIBLE mount. Do NOT draw any horse, animal, saddle or
seat — only the rider, posed as if sitting on a horse's back: thighs
horizontal and apart, the near leg bent down with the foot hanging below the
hips as if in a stirrup, the far leg mostly hidden, back upright.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale,
strict SIDE VIEW FACING RIGHT in every pose, the hips at the same height in
every pose of a row. Wide empty space between every figure — keep the sword
tip of one figure far from the next figure; nothing touches or overlaps; no
shadows, no ground, no flying swords, no talismans, no glow or aura.
- Row 1 – riding: 4 frames of a gentle riding bob (body rises and settles,
  ribbon, hair and sleeves sway), the sword held low at his side.
- Row 2 – riding attack: a 4-frame flying-sword cast from the saddle, upper
  body only (legs stay seated): the two-finger sword mudra raised by the
  forehead, then sweeping forward, then pointed straight ahead fully
  extended, recovery; the sword stays held low in the other hand.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Huyền Thổ Quán – nữ – Hoàng Kim — lưu thành `hero_tho_f_gold.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_tho_f.png` (nhân vật) rồi
`art_in/hero_tho_m_gold.png` (bộ Hoàng Kim nam đã đạt, để lấy kiểu giáp và áo
navy).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young Taoist swordswoman, same gentle smile, long dark brown hair with
the top in a high bun, the golden-yellow ribbon and white flower, art style,
outline and chibi proportions, same figure scale) and the SAME 12 poses in
the SAME layout, now wearing the female version of the legendary golden set
"Mountain-Sealing Earth" shown on the SECOND sheet: her Taoist robe is now
DEEP NAVY-BLUE cloth with wide sleeves and white under-robe panels (the
cloth must be clearly navy blue, not yellow), worn under polished gold plate
armour engraved with trigram and mountain patterns, shaped slimmer and more
graceful; gold shoulder guards shaped like small mountain peaks with amber
gems; an ornate gold yin-yang hair crown and a gold beaded tassel in her
bun; gold bracers and gold greaves with amber studs; a navy and gold sash
with a gold yin-yang buckle; her jian sword now has a GOLD blade engraved
with trigrams, an ornate gold crossguard with an amber gem. It must read
clearly as rich, high-level gold armour at small size, but she stays
graceful (no bulky full plate, face fully visible, no helmet).

LAYOUT: exactly 3 rows × 4 poses = 12 figures, all the same size and scale,
full body, feet on the same ground line in each row, strict SIDE VIEW FACING
RIGHT in every pose. Wide empty space between every figure — keep the sword
tip of one figure far from the next figure; nothing touches or overlaps; no
shadows on the ground, no flying swords, no talismans, no golden rings, no
glow, haze or aura, no effects that join two figures.
- Row 1 – idle: calm upright Taoist stance, sword held low pointing down and
  forward, the other hand raised in a two-finger sword mudra in front of the
  chest; 4 frames of a gentle breathing loop (chest rises, ribbon, hair and
  sleeves sway).
- Row 2 – run: a 4-frame running cycle (contact, passing, contact with the
  other leg, passing), body leaning forward, sword held back low behind her,
  sleeves and ribbon flowing behind.
- Row 3 – attack: a 4-frame flying-sword cast: sword hand pulled back to the
  hip, two-finger mudra raised up beside the forehead, then the mudra arm
  sweeps forward and points straight ahead at the target, fully extended,
  sleeve flaring, then recovery back to stance.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

### Huyền Thổ Quán – nữ – Hoàng Kim cưỡi — lưu thành `hero_tho_f_gold_ride.png`

Gửi kèm 2 ảnh theo thứ tự: `art_in/hero_tho_f_gold.png` (bộ giáp) rồi
`art_in/hero_tho_f_ride.png` (tư thế ngồi).

```
Two sprite sheets are attached. Draw the SAME character as the FIRST sheet
(same young Taoist swordswoman, same face, long dark brown hair with the top
in a high bun under the gold yin-yang crown, white flower, golden-yellow
ribbon, DEEP NAVY-BLUE robe with white under-panels under the golden
"Mountain-Sealing Earth" armour with small mountain-peak shoulder guards,
gold-bladed jian sword, art style, outline and chibi proportions, same
figure scale), copying the seated poses and the layout of the SECOND sheet
exactly: she is RIDING, seated astride an INVISIBLE mount. Do NOT draw any
horse, animal, saddle or seat — only the rider, posed as if sitting on a
horse's back: thighs horizontal and apart, the near leg bent down with the
foot hanging below the hips as if in a stirrup, the far leg mostly hidden,
back upright.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale,
strict SIDE VIEW FACING RIGHT in every pose, the hips at the same height in
every pose of a row. Wide empty space between every figure — keep the sword
tip of one figure far from the next figure; nothing touches or overlaps; no
shadows, no ground, no flying swords, no talismans, no glow or aura.
- Row 1 – riding: 4 frames of a gentle riding bob (body rises and settles,
  ribbon, hair and sleeves sway), the sword held low at her side.
- Row 2 – riding attack: a 4-frame flying-sword cast from the saddle, upper
  body only (legs stay seated): the two-finger sword mudra raised by the
  forehead, then sweeping forward, then pointed straight ahead fully
  extended, recovery; the sword stays held low in the other hand.

Fully transparent background with NO haze, mist, gradient or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

## Thi triển chiêu, trúng đòn, ngã (sheet `_act`)

Mỗi sheet đứng (thường và Hoàng Kim) thêm **một ảnh**
`hero_<phái>_<m|f>[_gold]_act.png`: 2 hàng × 4 hình. Phái chưa có ảnh này vẫn
chạy bình thường (dùng động tác đánh và nháy trắng như cũ).

| Hàng | Động tác | Game dùng khi |
|---|---|---|
| 1 | Thi triển (cast) | mỗi lần dùng chiêu thức/tuyệt kỹ, 4 hình trong ~0,33 s |
| 2 | Trúng đòn ×2, ngã, nằm (hurt) | hình 1–2 khi bị đánh trúng; hình 3–4 khi gục |

**Hình 1 hàng 1 phải đứng thẳng, cao bằng tư thế đứng thở**: công cụ lấy chiều
cao hình này để chỉnh cỡ cho khớp sheet đứng. Không vẽ hiệu ứng chiêu (lửa,
sét, khí…): game tự vẽ hiệu ứng.

### Liệt Hỏa Bang – nam — lưu thành `hero_hoa_m_act.png`

Gửi kèm `art_in/hero_hoa_m.png` (sheet đứng đã đạt của chính nhân vật này).

```
Using the attached sprite sheet, draw the SAME character (same face, outfit,
colours, headband, saber, art style, outline and chibi proportions, same
figure scale) in a new 2D sprite sheet of extra poses.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the attached sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the
same ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no glow, no magic effects (the
game draws fire and energy itself).
- Row 1 – casting a martial skill:
  1) standing upright in a ready stance, exactly as tall as his idle pose,
     saber held low, the free hand drawn back to the hip, gathering power;
  2) knees bent, saber swept back behind him, free palm pulled to the chest;
  3) a powerful lunge forward: free palm thrust straight ahead at chest
     height, fingers open, saber trailing behind, headband tails whipping;
  4) holding the lunge, palm still forward, robe and headband settling.
- Row 2 – hit and falling:
  1) flinching from a hit in front: upper body jerked backward, eyes shut,
     one arm raised, feet still planted;
  2) staggering one step back, leaning back, saber arm flung out;
  3) knees buckling, falling backward (toward the left), saber slipping from
     his hand;
  4) lying flat on his back on the ground (head on the left, feet on the
     right), eyes closed, saber on the ground beside him.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

### Liệt Hỏa Bang – nữ — lưu thành `hero_hoa_f_act.png`

Gửi kèm **2 ảnh**: `art_in/hero_hoa_f.png` (sheet đứng của chính nhân vật
này) và `art_in/hero_hoa_m_act.png` (sheet tư thế đã đạt, để giữ bố cục).

```
The first attached image is the sprite sheet of a character; the second is an
approved sheet of extra poses for another character. Draw the SAME character
as the first sheet (same face, long hair with the red flower ornament,
headband, outfit, colours, saber, art style, outline, chibi proportions and
figure scale) in a new 2D sprite sheet with the SAME layout and the same 8
poses as the second sheet.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no glow, no magic effects.
- Row 1 – casting a martial skill:
  1) standing upright in a ready stance, exactly as tall as her idle pose,
     saber held low, the free hand drawn back to the hip, gathering power;
  2) knees bent, saber swept back behind her, free palm pulled to the chest;
  3) a powerful lunge forward: free palm thrust straight ahead at chest
     height, fingers open, saber trailing behind, hair and headband whipping;
  4) holding the lunge, palm still forward, robe, hair and headband settling.
- Row 2 – hit and falling:
  1) flinching from a hit in front: upper body jerked backward, eyes shut,
     one arm raised, feet still planted;
  2) staggering one step back, leaning back, saber arm flung out;
  3) knees buckling, falling backward (toward the left), saber slipping from
     her hand;
  4) lying flat on her back on the ground (head on the left, feet on the
     right), eyes closed, hair spread on the ground, saber beside her.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

### Kim Cang Tự – nam — lưu thành `hero_kim_m_act.png`

Gửi kèm **2 ảnh**: `art_in/hero_kim_m.png` (sheet đứng của chính nhân vật
này) và `art_in/hero_hoa_m_act.png` (sheet tư thế đã đạt, để giữ bố cục).
Hình 1 hàng 1: gậy cầm **chéo thấp như tư thế đứng, không cao quá đầu**.

```
The first attached image is the sprite sheet of a character; the second is an
approved sheet of extra poses for another character. Draw the SAME character
as the first sheet (same bald warrior monk, face, saffron robe, prayer beads,
sash, leg wraps, the long dark staff with the gold ringed head, art style,
outline, chibi proportions and figure scale) in a new 2D sprite sheet with
the SAME layout as the second sheet: 2 rows of 4 poses, the second row the
same hit-and-fall sequence.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; the staff of
one figure must never reach or overlap the next figure; nothing touches; no
shadows, no ground, no glow, no aura, no magic effects.
- Row 1 – casting a martial skill:
  1) standing upright in his idle stance, exactly as tall as his idle pose,
     staff held diagonally across the body pointing forward and down, the
     staff top NOT higher than his head, the free hand raised before the
     chest in a one-hand prayer gesture;
  2) knees bent, the staff swept back low behind him in one hand, the other
     palm still in the prayer gesture, eyes closed in focus;
  3) a powerful step forward: the staff swung round and slammed down in
     front of him, its gold head striking the ground at his front foot, gold
     rings flying, robe and sash whipping;
  4) holding the strike, both hands on the planted staff, robe settling.
- Row 2 – hit and falling:
  1) flinching from a hit in front: upper body jerked backward, eyes shut,
     one arm raised, feet still planted, staff held low;
  2) staggering one step back, leaning back, staff arm flung out;
  3) knees buckling, falling backward (toward the left), the staff slipping
     from his hand;
  4) lying flat on his back on the ground (head on the left, feet on the
     right), eyes closed, the staff on the ground beside him.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

### Kim Cang Tự – nữ — lưu thành `hero_kim_f_act.png`

Gửi kèm **2 ảnh**: `art_in/hero_kim_f.png` (sheet đứng của chính nhân vật
này) và `art_in/hero_kim_m_act.png` (sheet tư thế Kim nam đã đạt, để giữ bố
cục và động tác). Hình 1 hàng 1: gậy cầm **chéo thấp, không cao quá đầu**.

```
The first attached image is the sprite sheet of a character; the second is an
approved sheet of extra poses for another character of the same sect. Draw
the SAME character as the first sheet (same young warrior nun, face, grey
headscarf with its flowing tails, saffron robe, prayer beads, sash, leg
wraps, the long dark staff with the gold ringed head, art style, outline,
chibi proportions and figure scale) in a new 2D sprite sheet with the SAME
layout and the same 8 poses as the second sheet.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; the staff of
one figure must never reach or overlap the next figure; nothing touches; no
shadows, no ground, no glow, no aura, no magic effects.
- Row 1 – casting a martial skill:
  1) standing upright in her idle stance, exactly as tall as her idle pose,
     staff held diagonally across the body pointing forward and down, the
     staff top NOT higher than her head, the free hand raised before the
     chest in a one-hand prayer gesture;
  2) knees bent, the staff swept back low behind her in one hand, the other
     palm still in the prayer gesture, eyes closed in focus;
  3) a powerful step forward: the staff swung round and slammed down in
     front of her, its gold head striking the ground at her front foot, gold
     rings flying, robe and headscarf tails whipping;
  4) holding the strike, both hands on the planted staff, robe settling.
- Row 2 – hit and falling:
  1) flinching from a hit in front: upper body jerked backward, eyes shut,
     one arm raised, feet still planted, staff held low;
  2) staggering one step back, leaning back, staff arm flung out;
  3) knees buckling, falling backward (toward the left), the staff slipping
     from her hand;
  4) lying flat on her back on the ground (head on the left, feet on the
     right), eyes closed, the staff on the ground beside her.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

### Bách Độc Môn – nam — lưu thành `hero_moc_m_act.png`

Gửi kèm **2 ảnh**: `art_in/hero_moc_m.png` (sheet đứng của chính nhân vật
này) và `art_in/hero_hoa_m_act.png` (sheet tư thế đã đạt, để giữ bố cục và
hàng 2). Không vẽ khói độc hay phi tiêu bay: game tự vẽ.

```
The first attached image is the sprite sheet of a character; the second is an
approved sheet of extra poses for another character. Draw the SAME character
as the first sheet (same masked poison-sect assassin, face, topknot with the
purple ribbon, dark green robe with purple trim, bracers, sash with the green
poison flask and vials, the fan of 3 steel darts, art style, outline, chibi
proportions and figure scale) in a new 2D sprite sheet with the SAME layout
as the second sheet: 2 rows of 4 poses, the second row the same
hit-and-fall sequence.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no glow, no aura, no poison smoke,
no flying darts, no magic effects.
- Row 1 – casting a poison skill:
  1) standing upright in his idle stance, exactly as tall as his idle pose,
     darts held at chest height, the other hand on the poison flask at his
     sash;
  2) knees bent, both hands crossed in front of the chest, the darts in one
     hand and the unstoppered flask in the other, eyes narrowed;
  3) a sharp step forward: both arms flung wide open forward and to the
     sides as if scattering poison, hands open, robe and ribbon whipping;
  4) holding the wide open pose, arms still out, robe settling.
- Row 2 – hit and falling:
  1) flinching from a hit in front: upper body jerked backward, eyes shut,
     one arm raised, feet still planted;
  2) staggering one step back, leaning back, dart hand flung out;
  3) knees buckling, falling backward (toward the left), the darts slipping
     from his hand;
  4) lying flat on his back on the ground (head on the left, feet on the
     right), eyes closed, the darts on the ground beside him.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

### Bách Độc Môn – nữ — lưu thành `hero_moc_f_act.png`

Gửi kèm **2 ảnh**: `art_in/hero_moc_f.png` (sheet đứng của chính nhân vật
này) và `art_in/hero_moc_m_act.png` (sheet tư thế Mộc nam đã đạt, để giữ bố
cục và động tác). Màu áo phải **giống hệt sheet đứng** (bản nam lần trước bị
tô tối hơn, ngoại trang đổi màu kém hơn).

```
The first attached image is the sprite sheet of a character; the second is an
approved sheet of extra poses for another character of the same sect. Draw
the SAME character as the first sheet (same young female poison-sect
assassin with no face mask, face, high bun with the purple flower and
ribbon, long locks, outfit, the fan of 3 steel darts, art style, outline,
chibi proportions and figure scale) in a new 2D sprite sheet with the SAME
layout and the same 8 poses as the second sheet. Keep every colour of her
outfit EXACTLY as in the first sheet: same robe colours, same brightness, do
not darken or desaturate them.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no glow, no aura, no poison smoke,
no flying darts, no magic effects.
- Row 1 – casting a poison skill:
  1) standing upright in her idle stance, exactly as tall as her idle pose,
     darts held at chest height, the other hand on the poison flask at her
     sash;
  2) knees bent, both hands crossed in front of the chest, the darts in one
     hand and the unstoppered flask in the other, eyes narrowed;
  3) a sharp step forward: both arms flung wide open forward and to the
     sides as if scattering poison, hands open, hair and ribbon whipping;
  4) holding the wide open pose, arms still out, robe settling.
- Row 2 – hit and falling:
  1) flinching from a hit in front: upper body jerked backward, eyes shut,
     one arm raised, feet still planted;
  2) staggering one step back, leaning back, dart hand flung out;
  3) knees buckling, falling backward (toward the left), the darts slipping
     from her hand;
  4) lying flat on her back on the ground (head on the left, feet on the
     right), eyes closed, hair spread on the ground, the darts beside her.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

### Bích Thủy Am – nam — lưu thành `hero_thuy_m_act.png`

Gửi kèm **2 ảnh**: `art_in/hero_thuy_m.png` (sheet đứng của chính nhân vật
này) và `art_in/hero_hoa_m_act.png` (sheet tư thế đã đạt, để giữ bố cục và
hàng 2). Không vẽ nước, băng hay luồng kiếm khí: game tự vẽ. Hình 1: kiếm
cầm **thấp như tư thế đứng**, không giơ cao quá đầu.

```
The first attached image is the sprite sheet of a character; the second is an
approved sheet of extra poses for another character. Draw the SAME character
as the first sheet (same elegant water-sect swordsman, face, topknot with the
silver crown pin and light-blue ribbon, long locks, white robe with
light-blue wave patterns, sash, jade pendant, the straight sword, art style,
outline, chibi proportions and figure scale) in a new 2D sprite sheet with
the SAME layout as the second sheet: 2 rows of 4 poses, the second row the
same hit-and-fall sequence. Keep every colour of his outfit EXACTLY as in the
first sheet.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; the sword of
one figure must never reach or overlap the next figure; nothing touches; no
shadows, no ground, no glow, no aura, no water, ice or sword-light effects.
- Row 1 – casting a sword skill:
  1) standing upright in his idle stance, exactly as tall as his idle pose,
     sword held low and pointing down and back as in idle, the free hand in
     a two-finger sword mudra before the chest;
  2) knees slightly bent, the sword raised vertical before his face (its
     tip no higher than the top of his topknot), the two-finger mudra
     touching the flat of the blade, eyes closed in focus;
  3) a long lunge forward: the sword thrust straight ahead at chest height,
     arm fully extended, the two-finger mudra pointing back behind him, robe,
     sleeves and ribbon whipping;
  4) holding the thrust, the sword still pointing ahead, robe settling.
- Row 2 – hit and falling:
  1) flinching from a hit in front: upper body jerked backward, eyes shut,
     one arm raised, feet still planted, sword held low;
  2) staggering one step back, leaning back, sword arm flung out;
  3) knees buckling, falling backward (toward the left), the sword slipping
     from his hand;
  4) lying flat on his back on the ground (head on the left, feet on the
     right), eyes closed, hair spread on the ground, the sword beside him.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

### Bích Thủy Am – nữ — lưu thành `hero_thuy_f_act.png`

Gửi kèm **2 ảnh**: `art_in/hero_thuy_f.png` (sheet đứng của chính nhân vật
này) và `art_in/hero_thuy_m_act.png` (sheet tư thế Thủy nam đã đạt, để giữ bố
cục và động tác). Hình 1: kiếm cầm **thấp như tư thế đứng**.

```
The first attached image is the sprite sheet of a character; the second is an
approved sheet of extra poses for another character of the same sect. Draw
the SAME character as the first sheet (same elegant water-sect swordswoman,
face, hair ornament and light-blue ribbon, long hair, white robe with
light-blue patterns, sash, pendant, the straight sword, art style, outline,
chibi proportions and figure scale) in a new 2D sprite sheet with the SAME
layout and the same 8 poses as the second sheet. Keep every colour of her
outfit EXACTLY as in the first sheet.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; the sword of
one figure must never reach or overlap the next figure; nothing touches; no
shadows, no ground, no glow, no aura, no water, ice or sword-light effects.
- Row 1 – casting a sword skill:
  1) standing upright in her idle stance, exactly as tall as her idle pose,
     sword held low and pointing down and back as in idle, the free hand in
     a two-finger sword mudra before the chest;
  2) knees slightly bent, the sword raised vertical before her face (its
     tip no higher than the top of her hair), the two-finger mudra touching
     the flat of the blade, eyes closed in focus;
  3) a long lunge forward: the sword thrust straight ahead at chest height,
     arm fully extended, the two-finger mudra pointing back behind her, robe,
     sleeves, hair and ribbon whipping;
  4) holding the thrust, the sword still pointing ahead, robe settling.
- Row 2 – hit and falling:
  1) flinching from a hit in front: upper body jerked backward, eyes shut,
     one arm raised, feet still planted, sword held low;
  2) staggering one step back, leaning back, sword arm flung out;
  3) knees buckling, falling backward (toward the left), the sword slipping
     from her hand;
  4) lying flat on her back on the ground (head on the left, feet on the
     right), eyes closed, hair spread on the ground, the sword lying on the
     ground a little apart from her body.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

### Huyền Thổ Quán – nam — lưu thành `hero_tho_m_act.png`

Gửi kèm **2 ảnh**: `art_in/hero_tho_m.png` (sheet đứng của chính nhân vật
này) và `art_in/hero_hoa_m_act.png` (sheet tư thế đã đạt, để giữ bố cục và
hàng 2). Không vẽ kiếm bay, bùa, vòng sáng: game tự vẽ. Lần đầu ChatGPT vẽ
kiếm vàng và áo ngả xanh đen: prompt đã ghim lại màu, nếu vẫn sai thì nhắc
"the blade must be silver-white, the robe bright golden-yellow like the first
sheet".

```
The first attached image is the sprite sheet of a character; the second is an
approved sheet of extra poses for another character. Draw the SAME character
as the first sheet (same Taoist swordsman, face, bun with the gold yin-yang
crown and golden-yellow ribbon, long hair, golden-yellow robe with navy
borders, sash, gourd and medallion, the straight jian sword, art style,
outline, chibi proportions and figure scale) in a new 2D sprite sheet with
the SAME layout as the second sheet: 2 rows of 4 poses, the second row the
same hit-and-fall sequence. Keep every colour of his outfit EXACTLY as in the
first sheet: the robe is mostly bright golden-yellow with navy only on its
borders and the trousers (not a navy robe with gold patterns), and the sword
blade is pale silver-white steel, NOT gold.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no flying swords, no talismans,
no golden rings, no glow, haze or aura, no magic effects.
- Row 1 – casting an earth skill:
  1) standing upright in his idle stance, exactly as tall as his idle pose,
     sword held low pointing down and forward, the other hand in a
     two-finger sword mudra in front of the chest;
  2) feet set wide, the two-finger mudra raised up beside the forehead, the
     sword hand pulled back to the hip, eyes closed in focus;
  3) sinking into a deep horse stance: both palms (sword still in one hand)
     pushed firmly down toward the ground in front of him, sleeves and robe
     flaring out, ribbon and hair whipping;
  4) holding the low stance, palms still pressing down, robe settling.
- Row 2 – hit and falling:
  1) flinching from a hit in front: upper body jerked backward, eyes shut,
     one arm raised, feet still planted, sword held low;
  2) staggering one step back, leaning back, sword arm flung out;
  3) knees buckling, falling backward (toward the left), the sword slipping
     from his hand;
  4) lying flat on his back on the ground (head on the left, feet on the
     right), eyes closed, hair spread on the ground, the sword lying on the
     ground a little apart from his body.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

### Huyền Thổ Quán – nữ — lưu thành `hero_tho_f_act.png`

Gửi kèm **2 ảnh**: `art_in/hero_tho_f.png` (sheet đứng của chính nhân vật
này) và `art_in/hero_tho_m_act.png` (sheet tư thế Thổ nam đã đạt, để giữ bố
cục và động tác).

```
The first attached image is the sprite sheet of a character; the second is an
approved sheet of extra poses for another character of the same sect. Draw
the SAME character as the first sheet (same Taoist swordswoman, face, hair
crown, golden-yellow ribbon, long hair, outfit, the straight jian sword, art
style, outline, chibi proportions and figure scale) in a new 2D sprite sheet
with the SAME layout and the same 8 poses as the second sheet. Keep every
colour of her outfit EXACTLY as in the first sheet: the robe stays as bright
golden-yellow as there, and the sword blade stays pale silver-white steel,
NOT gold.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no flying swords, no talismans,
no golden rings, no glow, haze or aura, no magic effects.
- Row 1 – casting an earth skill:
  1) standing upright in her idle stance, exactly as tall as her idle pose,
     sword held low pointing down and forward, the other hand in a
     two-finger sword mudra in front of the chest;
  2) feet set wide, the two-finger mudra raised up beside the forehead, the
     sword hand pulled back to the hip, eyes closed in focus;
  3) sinking into a deep horse stance: both palms (sword still in one hand)
     pushed firmly down toward the ground in front of her, sleeves and robe
     flaring out, ribbon and hair whipping;
  4) holding the low stance, palms still pressing down, robe settling.
- Row 2 – hit and falling:
  1) flinching from a hit in front: upper body jerked backward, eyes shut,
     one arm raised, feet still planted, sword held low;
  2) staggering one step back, leaning back, sword arm flung out;
  3) knees buckling, falling backward (toward the left), the sword slipping
     from her hand;
  4) lying flat on her back on the ground (head on the left, feet on the
     right), eyes closed, hair spread on the ground, the sword lying on the
     ground a little apart from her body.

Fully transparent background (no white haze or glow around the figures), no
text, no letters, no numbers, no frame borders, no grid lines.
```

### Bản Hoàng Kim (`hero_<phái>_<m|f>_gold_act.png`)

Mỗi ảnh gửi kèm **2 ảnh**: sheet đứng Hoàng Kim của chính nhân vật
(`hero_<phái>_<m|f>_gold.png`) và sheet tư thế thường đã đạt của chính nhân
vật đó (`hero_<phái>_<m|f>_act.png`): ChatGPT chỉ cần "mặc giáp vàng" cho 8
tư thế có sẵn.

#### Liệt Hỏa Bang – nam – Hoàng Kim — lưu thành `hero_hoa_m_gold_act.png`

Gửi kèm `art_in/hero_hoa_m_gold.png` và `art_in/hero_hoa_m_act.png`.

```
The first attached image is the sprite sheet of a character in his golden
armour set; the second is an approved sheet of 8 extra poses of the same
character in his plain robe. Draw the SAME 8 poses in the SAME layout as the
second sheet, but with the character dressed EXACTLY as in the first sheet:
the same gold lamellar armour with red flame engravings, phoenix-head
shoulder guards, gold bracers and greaves, red and gold sash, short crimson
cape and the golden flame-edged dao, the same face, hair and headband, art
style, outline, chibi proportions and figure scale as the first sheet.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no fire effects, no glow, haze or
aura, no magic effects.
- Row 1 – casting a martial skill, as in the second sheet: 1) standing
  upright, exactly as tall as his idle pose, saber held low, free hand drawn
  back to the hip; 2) knees bent, saber swept back, palm pulled to the
  chest; 3) a powerful lunge, free palm thrust straight ahead; 4) holding the
  lunge, cape and headband settling.
- Row 2 – hit and falling, as in the second sheet: 1) flinching back, eyes
  shut, arm raised; 2) staggering back; 3) falling backward (toward the
  left), the saber slipping from his hand; 4) lying flat on his back (head
  on the left), eyes closed, the saber on the ground a little apart from
  his body.

Fully transparent background with NO white haze, mist or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

#### Liệt Hỏa Bang – nữ – Hoàng Kim — lưu thành `hero_hoa_f_gold_act.png`

Gửi kèm `art_in/hero_hoa_f_gold.png` và `art_in/hero_hoa_f_act.png`.

```
The first attached image is the sprite sheet of a character in her golden
armour set; the second is an approved sheet of 8 extra poses of the same
character in her plain outfit. Draw the SAME 8 poses in the SAME layout as
the second sheet, but with the character dressed EXACTLY as in the first
sheet: the female "Blazing Heaven" gold lamellar armour with red flame engravings, small phoenix-head shoulder guards, gold bracers and greaves with ruby studs, red and gold sash, short crimson cape and the golden flame-edged dao; the same face and hair, art style, outline, chibi
proportions and figure scale as the first sheet. Keep the colours of the
first sheet exactly.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no glow, haze or aura, no magic
effects.
- Row 1 – casting a martial skill, as in the second sheet: 1) standing
  upright, exactly as tall as her idle pose, saber held low, free hand drawn
  back to the hip; 2) knees bent, saber swept back, palm pulled to the
  chest; 3) a powerful lunge, free palm thrust straight ahead; 4) holding the
  lunge, cape, hair and headband settling.
- Row 2 – hit and falling, as in the second sheet: 1) flinching back, eyes
  shut, arm raised; 2) staggering back; 3) falling backward (toward the
  left), the saber slipping from her hand; 4) lying flat on her back (head on
  the left), eyes closed, the saber on the ground a little apart from her body.

Fully transparent background with NO white haze, mist or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

#### Kim Cang Tự – nam – Hoàng Kim — lưu thành `hero_kim_m_gold_act.png`

Gửi kèm `art_in/hero_kim_m_gold.png` và `art_in/hero_kim_m_act.png`.

```
The first attached image is the sprite sheet of a character in his golden
armour set; the second is an approved sheet of 8 extra poses of the same
character in his plain outfit. Draw the SAME 8 poses in the SAME layout as
the second sheet, but with the character dressed EXACTLY as in the first
sheet: the "Vajra Guardian" gold and saffron kasaya with gold lotus patterns over a red under-robe, arhat-face gold shoulder guards, gold chest plate, gold bracers and shin guards, the small solid gold halo ring behind the head and the all-gold ringed khakkhara staff; the same face and hair, art style, outline, chibi
proportions and figure scale as the first sheet. Keep the colours of the
first sheet exactly.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no glow, haze or aura, no magic
effects.
- Row 1 – casting a martial skill, as in the second sheet: 1) standing
  upright in his idle stance, exactly as tall as his idle pose, staff held
  low and diagonal (its top NOT higher than his head), free hand in a
  one-hand prayer gesture; 2) knees bent, the staff swept back low, eyes
  closed; 3) the staff swung round and slammed down in front, its gold head
  striking the ground, rings flying; 4) holding the strike, both hands on
  the planted staff.
- Row 2 – hit and falling, as in the second sheet: 1) flinching back, eyes
  shut, arm raised; 2) staggering back; 3) falling backward (toward the
  left), the staff slipping from his hand; 4) lying flat on his back (head on
  the left), eyes closed, the staff on the ground a little apart from his body.

Fully transparent background with NO white haze, mist or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

#### Kim Cang Tự – nữ – Hoàng Kim — lưu thành `hero_kim_f_gold_act.png`

Gửi kèm `art_in/hero_kim_f_gold.png` và `art_in/hero_kim_f_act.png`.

```
The first attached image is the sprite sheet of a character in her golden
armour set; the second is an approved sheet of 8 extra poses of the same
character in her plain outfit. Draw the SAME 8 poses in the SAME layout as
the second sheet, but with the character dressed EXACTLY as in the first
sheet: the female "Vajra Guardian" gold and saffron kasaya with gold lotus patterns over a red under-robe, the grey nun's cap, small guardian-face gold shoulder guards, gold chest plate, gold bracers and shin guards, the small solid gold halo ring behind the head and the all-gold ringed khakkhara staff; the same face and hair, art style, outline, chibi
proportions and figure scale as the first sheet. Keep the colours of the
first sheet exactly.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no glow, haze or aura, no magic
effects.
- Row 1 – casting a martial skill, as in the second sheet: 1) standing
  upright in her idle stance, exactly as tall as her idle pose, staff held
  low and diagonal (its top NOT higher than her head), free hand in a
  one-hand prayer gesture; 2) knees bent, the staff swept back low, eyes
  closed; 3) the staff swung round and slammed down in front, its gold head
  striking the ground, rings flying; 4) holding the strike, both hands on
  the planted staff.
- Row 2 – hit and falling, as in the second sheet: 1) flinching back, eyes
  shut, arm raised; 2) staggering back; 3) falling backward (toward the
  left), the staff slipping from her hand; 4) lying flat on her back (head on
  the left), eyes closed, the staff on the ground a little apart from her body.

Fully transparent background with NO white haze, mist or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

#### Bách Độc Môn – nam – Hoàng Kim — lưu thành `hero_moc_m_gold_act.png`

Gửi kèm `art_in/hero_moc_m_gold.png` và `art_in/hero_moc_m_act.png`.

```
The first attached image is the sprite sheet of a character in his golden
armour set; the second is an approved sheet of 8 extra poses of the same
character in his plain outfit. Draw the SAME 8 poses in the SAME layout as
the second sheet, but with the character dressed EXACTLY as in the first
sheet: the "Myriad Venom Spider" gold mesh-and-plate armour over the dark green robe with purple trim, spider-shaped gold shoulder guards, the gold half-mask, gold bracers and greaves with emerald studs, the purple and gold sash with the poison flask, and the gold darts with emerald tips; the same face and hair, art style, outline, chibi
proportions and figure scale as the first sheet. Keep the colours of the
first sheet exactly.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no glow, haze or aura, no magic
effects.
- Row 1 – casting a poison skill, as in the second sheet: 1) standing
  upright in his idle stance, exactly as tall as his idle pose, darts at
  chest height, the other hand on the poison flask; 2) knees bent, hands
  crossed at the chest, darts in one hand, the open flask in the other;
  3) a sharp step forward, both arms flung wide open as if scattering
  poison; 4) holding the wide open pose. No poison smoke, no flying darts.
- Row 2 – hit and falling, as in the second sheet: 1) flinching back, eyes
  shut, arm raised; 2) staggering back; 3) falling backward (toward the
  left), the darts slipping from his hand; 4) lying flat on his back (head on
  the left), eyes closed, the darts on the ground a little apart from his body.

Fully transparent background with NO white haze, mist or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

#### Bách Độc Môn – nữ – Hoàng Kim — lưu thành `hero_moc_f_gold_act.png`

Gửi kèm `art_in/hero_moc_f_gold.png` và `art_in/hero_moc_f_act.png`.

```
The first attached image is the sprite sheet of a character in her golden
armour set; the second is an approved sheet of 8 extra poses of the same
character in her plain outfit. Draw the SAME 8 poses in the SAME layout as
the second sheet, but with the character dressed EXACTLY as in the first
sheet: the female "Myriad Venom Spider" gold mesh-and-plate armour over the mauve robe, small spider-shaped gold shoulder guards, the gold spider hairpin (no face mask), gold bracers and greaves with emerald studs, the purple and gold sash with the poison flask, and the gold darts with emerald tips; the same face and hair, art style, outline, chibi
proportions and figure scale as the first sheet. Keep the colours of the
first sheet exactly.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no glow, haze or aura, no magic
effects.
- Row 1 – casting a poison skill, as in the second sheet: 1) standing
  upright in her idle stance, exactly as tall as her idle pose, darts at
  chest height, the other hand on the poison flask; 2) knees bent, hands
  crossed at the chest, darts in one hand, the open flask in the other;
  3) a sharp step forward, both arms flung wide open as if scattering
  poison; 4) holding the wide open pose. No poison smoke, no flying darts.
- Row 2 – hit and falling, as in the second sheet: 1) flinching back, eyes
  shut, arm raised; 2) staggering back; 3) falling backward (toward the
  left), the darts slipping from her hand; 4) lying flat on her back (head on
  the left), eyes closed, the darts on the ground a little apart from her body.

Fully transparent background with NO white haze, mist or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

#### Bích Thủy Am – nam – Hoàng Kim — lưu thành `hero_thuy_m_gold_act.png`

Gửi kèm `art_in/hero_thuy_m_gold.png` và `art_in/hero_thuy_m_act.png`.

```
The first attached image is the sprite sheet of a character in his golden
armour set; the second is an approved sheet of 8 extra poses of the same
character in his plain outfit. Draw the SAME 8 poses in the SAME layout as
the second sheet, but with the character dressed EXACTLY as in the first
sheet: the "Azure Tide" gold fish-scale armour trimmed with turquoise jade over the WHITE robe (the robe stays white), wave-shaped gold shoulder guards, the gold crown pin, gold bracers and greaves, the navy and gold sash with the jade pendant, and the gold-bladed jian; the same face and hair, art style, outline, chibi
proportions and figure scale as the first sheet. Keep the colours of the
first sheet exactly.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no glow, haze or aura, no magic
effects.
- Row 1 – casting a sword skill, as in the second sheet: 1) standing
  upright in his idle stance, exactly as tall as his idle pose, sword held
  low, free hand in a two-finger sword mudra; 2) the sword raised vertical
  before the face (tip no higher than the top of the hair), the mudra on the
  blade, eyes closed; 3) a long lunge, the sword thrust straight ahead at
  chest height; 4) holding the thrust. No water, ice or sword-light.
- Row 2 – hit and falling, as in the second sheet: 1) flinching back, eyes
  shut, arm raised; 2) staggering back; 3) falling backward (toward the
  left), the sword slipping from his hand; 4) lying flat on his back (head on
  the left), eyes closed, the sword on the ground a little apart from his body.

Fully transparent background with NO white haze, mist or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

#### Bích Thủy Am – nữ – Hoàng Kim — lưu thành `hero_thuy_f_gold_act.png`

Gửi kèm `art_in/hero_thuy_f_gold.png` và `art_in/hero_thuy_f_act.png`.

```
The first attached image is the sprite sheet of a character in her golden
armour set; the second is an approved sheet of 8 extra poses of the same
character in her plain outfit. Draw the SAME 8 poses in the SAME layout as
the second sheet, but with the character dressed EXACTLY as in the first
sheet: the female "Azure Tide" gold fish-scale armour trimmed with turquoise jade over the WHITE robe (the robe stays white), small wave-shaped gold shoulder guards, the gold hairpin, gold bracers and greaves, the navy and gold sash with the jade pendant, and the gold-bladed jian; the same face and hair, art style, outline, chibi
proportions and figure scale as the first sheet. Keep the colours of the
first sheet exactly.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no glow, haze or aura, no magic
effects.
- Row 1 – casting a sword skill, as in the second sheet: 1) standing
  upright in her idle stance, exactly as tall as her idle pose, sword held
  low, free hand in a two-finger sword mudra; 2) the sword raised vertical
  before the face (tip no higher than the top of the hair), the mudra on the
  blade, eyes closed; 3) a long lunge, the sword thrust straight ahead at
  chest height; 4) holding the thrust. No water, ice or sword-light.
- Row 2 – hit and falling, as in the second sheet: 1) flinching back, eyes
  shut, arm raised; 2) staggering back; 3) falling backward (toward the
  left), the sword slipping from her hand; 4) lying flat on her back (head on
  the left), eyes closed, the sword on the ground a little apart from her body.

Fully transparent background with NO white haze, mist or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

#### Huyền Thổ Quán – nam – Hoàng Kim — lưu thành `hero_tho_m_gold_act.png`

Gửi kèm `art_in/hero_tho_m_gold.png` và `art_in/hero_tho_m_act.png`.

```
The first attached image is the sprite sheet of a character in his golden
armour set; the second is an approved sheet of 8 extra poses of the same
character in his plain outfit. Draw the SAME 8 poses in the SAME layout as
the second sheet, but with the character dressed EXACTLY as in the first
sheet: the "Mountain-Sealing Earth" gold plate armour over the DEEP NAVY-BLUE robe (the cloth stays navy blue, not yellow), mountain-peak gold shoulder guards, the large gold yin-yang hair crown, gold bracers and greaves, the navy and gold sash, and the gold-bladed jian; the same face and hair, art style, outline, chibi
proportions and figure scale as the first sheet. Keep the colours of the
first sheet exactly.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no glow, haze or aura, no magic
effects.
- Row 1 – casting an earth skill, as in the second sheet: 1) standing
  upright in his idle stance, exactly as tall as his idle pose, sword held
  low, the other hand in a two-finger sword mudra; 2) feet wide, the mudra
  raised beside the forehead, eyes closed; 3) sinking into a deep horse
  stance, both palms pushed down toward the ground; 4) holding the low
  stance. No flying swords, talismans or rings.
- Row 2 – hit and falling, as in the second sheet: 1) flinching back, eyes
  shut, arm raised; 2) staggering back; 3) falling backward (toward the
  left), the sword slipping from his hand; 4) lying flat on his back (head on
  the left), eyes closed, the sword on the ground a little apart from his body.

Fully transparent background with NO white haze, mist or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

#### Huyền Thổ Quán – nữ – Hoàng Kim — lưu thành `hero_tho_f_gold_act.png`

Gửi kèm `art_in/hero_tho_f_gold.png` và `art_in/hero_tho_f_act.png`.

```
The first attached image is the sprite sheet of a character in her golden
armour set; the second is an approved sheet of 8 extra poses of the same
character in her plain outfit. Draw the SAME 8 poses in the SAME layout as
the second sheet, but with the character dressed EXACTLY as in the first
sheet: the female "Mountain-Sealing Earth" gold plate armour over the DEEP NAVY-BLUE robe (the cloth stays navy blue, not yellow), small mountain-peak gold shoulder guards, the gold yin-yang hair crown, gold bracers and greaves, the navy and gold sash, and the gold-bladed jian; the same face and hair, art style, outline, chibi
proportions and figure scale as the first sheet. Keep the colours of the
first sheet exactly.

LAYOUT: exactly 2 rows × 4 poses = 8 figures, all the same size and scale as
the first sheet, strict SIDE VIEW FACING RIGHT in every pose, feet on the same
ground line in each row. Wide empty space between every figure; nothing
touches or overlaps; no shadows, no ground, no glow, haze or aura, no magic
effects.
- Row 1 – casting an earth skill, as in the second sheet: 1) standing
  upright in her idle stance, exactly as tall as her idle pose, sword held
  low, the other hand in a two-finger sword mudra; 2) feet wide, the mudra
  raised beside the forehead, eyes closed; 3) sinking into a deep horse
  stance, both palms pushed down toward the ground; 4) holding the low
  stance. No flying swords, talismans or rings.
- Row 2 – hit and falling, as in the second sheet: 1) flinching back, eyes
  shut, arm raised; 2) staggering back; 3) falling backward (toward the
  left), the sword slipping from her hand; 4) lying flat on her back (head on
  the left), eyes closed, the sword on the ground a little apart from her body.

Fully transparent background with NO white haze, mist or glow around the
figures, no text, no letters, no numbers, no frame borders, no grid lines.
```

Phái khác: gửi kèm sheet đứng tương ứng (bản Hoàng Kim thì gửi sheet
`_gold`), đổi "he/his/him" thành "she/her" cho bản nữ, và đổi hàng 1 theo vũ
khí: Kim "the staff planted upright beside him, the free hand raised in a
one-hand prayer mudra, then the staff swept in a wide circle and slammed
forward"; Mộc "the hands crossed at the chest, then flung open forward as if
casting a cloud of poison, no darts drawn"; Thủy "the sword held vertical
before the face, the other hand in a two-finger sword mudra, then the sword
thrust straight forward"; Thổ "the two-finger sword mudra raised
by the forehead, then both palms pushed down toward the ground".

## Ghi chú

Đã đủ 10 sheet (5 phái × nam/nữ). Mẹo đã kiểm chứng: gửi kèm một sheet đã đạt (cùng phái nếu có) + chân dung phái; vũ khí dài phải cầm thấp ở hàng đứng vì chiều cao hình đứng quyết định cỡ.

Đã có: tư thế cưỡi, bộ Hoàng Kim, ngoại trang (đổi màu áo vải). Nút "Ẩn mũ"
ẩn đi khi dùng hình vẽ tay (mũ đã vẽ liền vào hình).
