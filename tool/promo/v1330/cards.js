// Renders the animated show cards (golden heroes, the 21 bosses, the pets)
// from sprite sheets cut large, frame by frame, to cards/<name>/fNNNN.jpg.
// node cards.js <dir with hero/ boss/ pet/ sheets> [names] [only frame n]
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');
const [sheets, which = 'all', one] = process.argv.slice(2);
const ART = path.resolve(__dirname, '../../../assets/art').replace(/\\/g, '/');
const FPS = 30;
const cards = { heroes: 5, bosses: 4.2, dragons: 4.8, mounts: 2.6, end: 1 / 30 };
const S = {};
for (const d of ['hero', 'boss', 'pet', 'mount']) {
  for (const f of fs.readdirSync(path.join(sheets, d))) {
    if (f.endsWith('.json')) S[f.slice(0, -5)] = { ...JSON.parse(fs.readFileSync(path.join(sheets, d, f))), src: `file:///${path.resolve(sheets, d, f.slice(0, -5) + '.webp').replace(/\\/g, '/')}` };
  }
}

function pageMain({ S, ART }) {
  const c = document.querySelector('canvas').getContext('2d');
  const img = (src) => new Promise((ok, no) => { const i = new Image(); i.onload = () => ok(i); i.onerror = () => no(new Error(src)); i.src = src; });
  const ease = (x) => { x = Math.max(0, Math.min(1, x)); return 1 - Math.pow(1 - x, 3); };
  const bg = {};
  window.boot = async () => {
    for (const s of Object.values(S)) s.img = await img(s.src);
    for (const b of ['land_fortress', 'land_volcano', 'land_cloud', 'land_grass']) bg[b] = await img(`file:///${ART}/${b}.webp`);
    bg.icon = await img(`file:///${ART}/../../store/icon-512.png`);
    await document.fonts.load('900 80px PF', 'ẾỆ'); await document.fonts.load('80px BV', 'ẾỆ');
  };
  // A figure [h] tall standing at (x, y); [flip] faces left.
  const fig = (k, row, t, x, y, h, flip, glow, alpha = 1) => {
    const s = S[k], r = s.rows.indexOf(row);
    const n = row === 'idle' ? (s.idle ?? [0, 1, 2, 3])[Math.floor(t * 4) % (s.idle?.length ?? 4)] : Math.floor(t * (row === 'run' ? 9 : 8)) % 4;
    const z = h / (s.height ?? s.bodyH ?? s.baseY);
    c.save();
    c.globalAlpha = alpha * 0.45;
    c.fillStyle = '#000';
    c.beginPath(); c.ellipse(x, y, h * 0.34, h * 0.06, 0, 0, 7); c.fill();
    c.globalAlpha = alpha;
    c.translate(x, y);
    if (flip) c.scale(-1, 1);
    if (glow) { c.shadowColor = glow; c.shadowBlur = 36; }
    c.imageSmoothingQuality = 'high';
    c.drawImage(s.img, n * s.cellW, r * s.cellH, s.cellW, s.cellH, -s.anchorX * z, -s.baseY * z, s.cellW * z, s.cellH * z);
    c.restore();
  };
  const back = (b, t, dark = 0.5) => {
    const i = bg[b], z = Math.max(1920 / i.width, 1080 / i.height) * (1.06 + t * 0.012);
    c.filter = 'blur(5px)';
    c.drawImage(i, 960 - i.width * z / 2, 540 - i.height * z / 2, i.width * z, i.height * z);
    c.filter = 'none';
    c.fillStyle = `rgba(14,7,8,${dark})`; c.fillRect(0, 0, 1920, 1080);
  };
  const rays = (x, y, t, col) => {
    c.save(); c.translate(x, y); c.rotate(t * 0.15); c.globalCompositeOperation = 'lighter';
    for (let i = 0; i < 14; i++) {
      const g = c.createLinearGradient(0, 0, 0, -900); g.addColorStop(0, col); g.addColorStop(1, 'rgba(0,0,0,0)');
      c.fillStyle = g; c.rotate(Math.PI / 7); c.beginPath(); c.moveTo(0, 0); c.lineTo(-70, -900); c.lineTo(70, -900); c.fill();
    }
    c.restore();
  };
  const BOSSES = Object.keys(S).filter((k) => k.startsWith('boss_')).sort();
  // Golden and daily bosses spread among the field ones.
  const order = BOSSES.map((_, i) => BOSSES[(i * 8) % BOSSES.length]);
  window.frame = (name, t) => {
    c.clearRect(0, 0, 1920, 1080);
    if (name === 'heroes') {
      back('land_fortress', t); rays(960, 560, t, 'rgba(255,200,80,.13)');
      const L = ['hero_hoa_m_gold', 'hero_thuy_f_gold', 'hero_kim_m_gold', 'hero_moc_f_gold', 'hero_tho_m_gold'];
      [0, 4, 1, 3, 2].forEach((i) => {
        const e = ease((t - 0.1 - Math.abs(i - 2) * 0.22) / 0.45), left = i < 2 ? -1 : i > 2 ? 1 : 0;
        if (e <= 0) return;
        const x = 960 + (i - 2) * 350 + left * (1 - e) * 500, big = i === 2 ? 470 : 430;
        const strike = t > 2.2 && t < 3.2;
        fig(L[i], strike ? 'attack' : 'idle', strike ? t - 2.2 : t, x, 800 + (left ? 0 : (1 - e) * 200), big, i > 2, 'rgba(255,205,90,.8)', e);
      });
    } else if (name === 'bosses') {
      back('land_volcano', t, 0.55);
      const a = order.slice(0, 10), b = order.slice(10);
      a.forEach((k, i) => fig(k, 'run', t + i * 0.13, 1750 - i * 430 + t * 640, 430, 320, false, 'rgba(255,90,40,.55)'));
      b.forEach((k, i) => fig(k, 'run', t + i * 0.17, 170 + i * 430 - t * 700, 820, 330, true, 'rgba(255,90,40,.55)'));
    } else if (name === 'mounts') {
      back('land_grass', t, 0.35);
      // Galloping by, the nearest in front.
      [['ride_hanhuyet_kim', 1500, 640], ['ride_bachho', 1000, 660], ['ride_longma', 480, 650], ['ride_thanloc', -40, 640],
        ['ride_kylan_lam', 1250, 850], ['ride_tienhac', 680, 850], ['ride_kylan', 140, 860]].forEach(([k, x, y], i) =>
        fig(k, 'run', t + i * 0.11, x + t * (i < 4 ? 250 : 330), y, i < 4 ? 330 : 430, false, 'rgba(255,215,110,.5)'));
    } else if (name === 'end') {
      window.frame('heroes', 2);
      c.filter = 'blur(7px)'; c.drawImage(c.canvas, 0, 0); c.filter = 'none';
      c.fillStyle = 'rgba(12,5,8,.62)'; c.fillRect(0, 0, 1920, 1080);
      c.drawImage(bg.icon, 840, 110, 240, 240);
      const text = (s, font, y, fill, lw) => {
        c.font = font; c.textAlign = 'center'; c.lineJoin = 'round'; c.strokeStyle = '#2a0f0a'; c.lineWidth = lw;
        c.strokeText(s, 960, y); c.fillStyle = fill; c.fillText(s, 960, y);
      };
      const g = c.createLinearGradient(0, 400, 0, 530); g.addColorStop(0, '#fff3c0'); g.addColorStop(1, '#e2a83a');
      text('KIẾM HIỆP NGŨ HÀNH', '900 132px PF', 525, g, 16);
      text('Bản 1.33 · Diện mạo mới', '56px BV', 635, '#f7ecd4', 10);
      c.fillStyle = '#b3261e'; c.strokeStyle = '#f3c14e'; c.lineWidth = 5;
      c.beginPath(); c.roundRect(480, 715, 960, 124, 30); c.fill(); c.stroke();
      text('CẬP NHẬT NGAY · CHƠI MIỄN PHÍ', '54px BV', 797, '#fff', 0.01);
      text('Google Play  ·  App Store', '46px BV', 925, '#ffd75a', 9);
    } else {
      back('land_cloud', t, 0.5);
      const cut = 2.35;
      if (t < cut) {
        ['beast_dragon', 'beast_dragon_1', 'beast_dragon_2'].forEach((k, i) => {
          const e = ease((t - 0.1 - i * 0.5) / 0.4);
          if (e <= 0) return;
          const x = 380 + i * 580, h = [310, 340, 430][i];
          if (i === 2) rays(x, 560, t, 'rgba(255,215,110,.16)');
          fig(k, 'idle', t, x, 790 + Math.sin(t * 2.4 + i) * 8, h * (0.8 + 0.2 * e), false, ['rgba(120,190,255,.6)', 'rgba(220,230,255,.8)', 'rgba(255,205,90,.9)'][i], e);
          if (i < 2) {
            c.save(); c.globalAlpha = ease((t - 0.45 - i * 0.5) / 0.3); c.fillStyle = '#ffd75a'; c.shadowColor = '#000'; c.shadowBlur = 14;
            const ax = x + 285 + i * 8, ay = 560; c.beginPath();
            c.moveTo(ax - 36, ay - 12); c.lineTo(ax + 4, ay - 12); c.lineTo(ax + 4, ay - 34); c.lineTo(ax + 42, ay); c.lineTo(ax + 4, ay + 34); c.lineTo(ax + 4, ay + 12); c.lineTo(ax - 36, ay + 12);
            c.fill(); c.restore();
          }
        });
      } else {
        const u = t - cut;
        rays(960, 560, t, 'rgba(255,215,110,.12)');
        ['beast_tiger_2', 'beast_crane_2', 'beast_kylin_2', 'beast_fox_2', 'beast_turtle_2'].forEach((k, i) => {
          const e = ease((u - i * 0.1) / 0.35);
          if (e > 0) fig(k, 'idle', t, 230 + i * 365, 790 + (1 - e) * 120, [290, 350, 320, 320, 260][i], false, 'rgba(255,215,110,.6)', e);
        });
        if (u < 0.2) { c.fillStyle = `rgba(255,255,255,${0.7 * (1 - u / 0.2)})`; c.fillRect(0, 0, 1920, 1080); }
      }
    }
  };
}

(async () => {
  const html = path.resolve('cards/page.html');
  fs.mkdirSync('cards', { recursive: true });
  fs.writeFileSync(html, `<!DOCTYPE html><meta charset="utf-8"><style>@font-face{font-family:PF;font-weight:400 900;src:url(file:///${ART}/../fonts/PlayfairDisplay.ttf)}@font-face{font-family:BV;src:url(file:///${ART}/../fonts/BeVietnamPro-ExtraBold.ttf)}body{margin:0;background:#000}</style><canvas width="1920" height="1080" style="display:block"></canvas><script>(${pageMain})(${JSON.stringify({ S, ART })})</script>`);
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1920, height: 1080 } });
  page.on('pageerror', (e) => console.error(e.message));
  await page.goto('file:///' + html.replace(/\\/g, '/'));
  await page.evaluate(() => window.boot());
  for (const [name, len] of Object.entries(cards)) {
    if (which !== 'all' && !which.split(',').includes(name)) continue;
    const dir = `cards/${name}`;
    fs.mkdirSync(dir, { recursive: true });
    for (let i = 0; i < len * FPS; i++) {
      if (one && i !== +one) continue;
      await page.evaluate(([n, t]) => window.frame(n, t), [name, i / FPS]);
      await page.screenshot({ path: `${dir}/f${String(i).padStart(4, '0')}.jpg`, type: 'jpeg', quality: 94 });
    }
    console.log(name, Math.ceil(len * FPS), 'frames');
  }
  await browser.close();
})();
