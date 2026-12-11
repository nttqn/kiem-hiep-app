# Icon và feature graphic mới (nét vẽ tay của nhân vật/thú cưỡi mới)

Icon cũ (`store/icon-512.png`, `assets/icon/icon.png`) và feature graphic cũ
(`store/*/feature-graphic.png`) là hình code kiểu chibi phẳng, giờ lệch hẳn với
nhân vật vẽ tay trong game.

- **Icon:** ChatGPT vẽ trọn, **không chữ**. Full-bleed (tràn viền, không bo
  góc, không khung): cửa hàng tự bo góc. Lưu `art_in/store_icon.png`.
- **Feature graphic:** ChatGPT chỉ vẽ **phần hình, không chữ**, chừa trống dải
  trên cho tên game. Tên game và dòng phụ do `tool/gen_feature_test.dart` chèn
  bằng code cho 4 ngôn ngữ (vi, en, ko, zh_Hant). Tự viết thì AI hay sai dấu
  tiếng Việt. Lưu `art_in/store_feature.png`.

Ảnh hỏng thường gặp và câu sửa:
- Có chữ/ký tự → "absolutely no text, letters, numbers or symbols anywhere".
- Icon có viền/bo góc/nền trắng quanh → "full-bleed square, the painting fills
  every edge, no border, no rounded corners".
- Nhân vật khác trang phục → "keep each character exactly as in the attached
  sheets".

---

## Icon — lưu thành `art_in/store_icon.png`

Gửi kèm **2 ảnh**: `art_in/hero_hoa_m_gold.png` (Liệt Hỏa Bang nam, bộ Hoàng
Kim) và `art_in/hero_hoa_m.png`.

```
The attached images are sprite sheets of a game's hero (a fire-sect
swordsman). Paint a square mobile game APP ICON of THIS hero, in the same
painted art style, outline and colours as the sheets, keeping his face,
hair, headband and red-and-gold outfit exactly as in the FIRST sheet.

Composition: a bold close-up from the chest up, three-quarter view facing
slightly right, a fierce confident look, his broad saber raised diagonally
across the frame in front of him, its blade catching a bright glint. His
orange headband tails and hair whip in the wind. Behind him a huge glowing
golden-orange full moon over a dark crimson-to-violet dusk sky, with a few
drifting embers and sparks. Small and subtle near the lower edge, five
glowing orbs in the five-element colours (gold, green, blue, red, earth
brown) — they must not distract from the hero.

Strong silhouette that reads at a tiny size: the face and saber large and
centred, important parts inside the middle 80 % of the square (the store
rounds the corners). High contrast, rich saturated colours, crisp dark
outline, painted highlights.

FULL-BLEED SQUARE 1024×1024: the painting fills every edge, no border, no
frame, no rounded corners, no transparent areas, no white margin.
Absolutely no text, letters, numbers or symbols anywhere.
```

---

## Feature graphic — lưu thành `art_in/store_feature.png`

Gửi kèm **6 ảnh**: `art_in/hero_kim_m.png`, `art_in/hero_moc_f.png`,
`art_in/hero_hoa_m_gold.png`, `art_in/hero_thuy_f.png`,
`art_in/hero_tho_m.png`, `art_in/ride_kylan.png`.

```
The attached images are sprite sheets of a wuxia game: five heroes of five
martial sects (a monk with a staff, a poison-dart girl, a fire-sect
swordsman in red and gold, an ice-sword maiden, a sword taoist) and a fire
qilin mount.
Paint a wide promotional banner of them in the SAME painted art style,
outline and colours as the sheets, keeping every character's face, hair,
outfit and weapon exactly as in their own sheet.

Composition (wide 2.05:1 landscape, 2048×1000):
- The TOP THIRD of the image is left calm and EMPTY of characters and
  weapons: only sky, so a game title can be placed over it later.
- Bottom two thirds: the five heroes in a heroic line-up on a low ridge, the
  red-and-gold fire swordsman in the centre slightly in front and larger,
  riding the fire qilin rearing up; the other four in dynamic battle-ready
  poses either side of him, all facing the viewer at three-quarter view,
  weapons raised. Each hero has a soft glow of his or her element colour
  (gold, green, blue, red, earth brown) behind them.
- Background: a huge glowing golden full moon behind the centre hero, a dusk
  sky from deep crimson to violet, distant misty mountains and a pagoda
  silhouette, drifting embers and cherry petals.
- Nothing important within 5 % of the left and right edges.

Rich saturated colours, high contrast, crisp dark outline, cinematic light.
Absolutely no text, letters, numbers, logos or symbols anywhere.
```

Sau khi có ảnh, báo "rồi": mình cắt đúng 1024×500 (hoặc 1024×1024 cho
icon), chèn tên game 4 ngôn ngữ, cập nhật `store/icon-512.png`,
`assets/icon/icon.png` (icon trong máy, tạo lại bằng flutter_launcher_icons)
và `store/feature-graphic.png` (vi), `store/en/`, `store/ko/`.
