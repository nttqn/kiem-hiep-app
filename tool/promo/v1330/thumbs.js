// YouTube thumbnails from single figures cut out of the sheets:
// node thumbs.js <dir with <name>.png cuts> <out dir>
const path = require('path'), fs = require('fs');
const { chromium } = require('playwright');
const [cut, out] = process.argv.slice(2).map((p) => path.resolve(p).replace(/\\/g, '/'));
const K = path.resolve(__dirname, '../../..').replace(/\\/g, '/');
const im = (n, x, bottom, h, flip = 0, z = 1, f = '') => `<img style="position:absolute;left:${x}px;bottom:${bottom}px;height:${h}px;z-index:${z};transform:translateX(-50%) ${flip ? 'scaleX(-1)' : ''};filter:${f} drop-shadow(0 8px 14px #000)" src="file:///${cut}/${n}.png">`;
const glow = 'drop-shadow(0 0 16px rgba(255,200,80,.75))';
const page = (bg, big, small, art) => `<!DOCTYPE html><meta charset="utf-8"><style>
@font-face{font-family:PF;src:url(file:///${K}/assets/fonts/PlayfairDisplay.ttf)}
@font-face{font-family:BV;src:url(file:///${K}/assets/fonts/BeVietnamPro-ExtraBold.ttf)}
body{margin:0;width:1280px;height:720px;overflow:hidden;position:relative;background:#140a0a}
.bg{position:absolute;inset:0;background:url(file:///${K}/assets/art/${bg}.webp) center/cover;filter:brightness(.6) saturate(1.15)}
.sh{position:absolute;inset:0;background:linear-gradient(rgba(10,4,6,.78),rgba(10,4,6,0) 48%),linear-gradient(0deg,rgba(10,4,6,.6),transparent 22%)}
.t{position:absolute;top:8px;width:100%;text-align:center;font:900 136px/1.25 PF;white-space:nowrap;z-index:20;color:#ffd75a;-webkit-text-stroke:14px #3a0d08;paint-order:stroke fill;filter:drop-shadow(0 6px 8px #000)}
.b{position:absolute;right:26px;bottom:88px;z-index:21;font:46px/1 BV;color:#fff;background:#b3261e;border:5px solid #f3c14e;border-radius:18px;padding:16px 26px}
</style><div class="bg"></div><div class="sh"></div><div class="t">${big}</div><div class="b">${small}</div>${art}`;
const T = {
  'thumbnail-F-dien-mao-moi': page('land_volcano', 'DIỆN MẠO MỚI', 'BẢN 1.33',
    im('boss_whiteDragon', 190, 190, 380) + im('boss_gbFire', 690, 220, 330, 1) + im('boss_kylin', 1075, 190, 390, 1) +
    im('hero_moc_f_gold', 235, 14, 370, 0, 5, glow) + im('hero_kim_m_gold', 565, 14, 410, 0, 6, glow) + im('hero_thuy_f_gold', 860, 14, 370, 1, 5, glow)),
  'thumbnail-G-linh-thu-tien-hoa': page('land_cloud', 'LINH THÚ TIẾN HÓA', 'BẢN 1.33',
    im('beast_dragon', 190, 70, 230, 0, 3) + im('beast_dragon_1', 520, 70, 320, 0, 4) + im('beast_dragon_2', 960, 90, 450, 0, 5, glow)).replace('900 136px', '900 112px').replace('top:8px', 'top:26px'),
};
(async () => {
  const b = await chromium.launch(), p = await b.newPage({ viewport: { width: 1280, height: 720 } });
  for (const [n, h] of Object.entries(T)) {
    fs.writeFileSync('thumb.html', h);
    await p.goto('file:///' + path.resolve('thumb.html').replace(/\\/g, '/'));
    await p.waitForTimeout(600);
    await p.screenshot({ path: `${out}/${n}.png` });
  }
  await b.close();
})();
