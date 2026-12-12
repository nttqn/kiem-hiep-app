// Cuts a ChatGPT pet or boss sprite sheet into an even game sheet.
//
// In:  art_in/beast_<look>[_<stage>].png — 3 rows (idle, run, attack) of 4
//      figures each, side view, head facing right (see
//      tool/art_prompts_pet.md); art_in/boss_<mob id>.png alike (see
//      tool/art_prompts_boss.md). Figures are found by the empty bands
//      between them, as tool/hero_sheet.js does.
// Out: assets/art/pet/beast_<look>[_<stage>].webp + .json — every frame in
//      an equal cell, its lowest point on one baseline, the body's centre
//      (ink centroid) on the anchor column; scaled so a standing frame is
//      HEIGHT_PX tall.
//
// node tool/pet_sheet.js <project root> [preview dir] [only names]
// (sharp must be resolvable, e.g. NODE_PATH=<dir with node_modules>)
const sharp = require('sharp');
const path = require('path');
const fs = require('fs');
const { keyBackground, bands } = require('./hero_sheet.js');

const root = process.argv[2];
const preview = process.argv[3];
const only = process.argv[4];
const inDir = path.join(root, 'art_in');
const outRoot = path.join(root, 'assets', 'art');

const ROWS = ['idle', 'run', 'attack'];
const COLS = 4;
/// Height of a standing frame in the output, pixels.
const PET_PX = 150, BOSS_PX = 240;
/// The order the standing frames are played in, four a second, where 0-3
/// straight looks wrong (eyes shut in two of them, say).
const IDLE = {
  beast_tiger: [2, 2, 2, 3, 3, 3, 2, 2, 0], // a blink every two seconds
  beast_fox: [0, 0, 2, 2, 3, 3, 0, 1],
  beast_turtle: [0, 0, 1, 1, 0, 0, 2, 3],
};

/// Sheets with a pale glow left round the figures by the usual cut: the
/// alpha below which a pixel goes, and from which it is solid.
const ALPHA = { boss_gbBandit: [222, 238] };

/// Frames that leave the ground (every frame is set on the baseline), in
/// output pixels: a jiangshi hops.
const RISE = {
  boss_zombieKing: { run: [0, 0, 34, 12] },
};

async function cut(name) {
  const boss = name.startsWith('boss_');
  const HEIGHT_PX = boss ? BOSS_PX : PET_PX;
  const outDir = path.join(outRoot, boss ? 'boss' : 'pet');
  fs.mkdirSync(outDir, { recursive: true });
  const { data, info } = await sharp(path.join(inDir, name + '.png')).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  const w = info.width, h = info.height;
  keyBackground(data, w, h);
  let mid = 0;
  for (let i = 3; i < data.length; i += 4) if (data[i] > 50 && data[i] < 200) mid++;
  const haze = mid / (w * h) > 0.1;
  const [lo, hi] = ALPHA[name] || (haze ? [170, 240] : [60, 220]);
  for (let i = 3; i < data.length; i += 4) {
    const a = data[i];
    data[i] = a <= lo ? 0 : a >= hi ? 255 : Math.round((a - lo) * 255 / (hi - lo));
  }
  if (haze) console.log(name, 'haze background: hard alpha cut');
  const ink = (x, y) => data[(y * w + x) * 4 + 3] > 0;

  const rowCount = new Array(h).fill(0);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (ink(x, y)) rowCount[y]++;
  const rows = bands(rowCount, h * 0.02, ROWS.length);
  if (rows.length !== ROWS.length) throw new Error(`${name}: found ${rows.length} rows, need ${ROWS.length}`);

  const frames = []; // {row, x0, x1, y0, y1, ax}
  rows.forEach(([ry0, ry1], ri) => {
    const colCount = new Array(w).fill(0);
    for (let y = ry0; y < ry1; y++) for (let x = 0; x < w; x++) if (ink(x, y)) colCount[x]++;
    const cols = bands(colCount, w * 0.012, COLS);
    if (cols.length !== COLS) throw new Error(`${name}: row ${ROWS[ri]} has ${cols.length} figures, need ${COLS}`);
    for (const [x0, x1] of cols) {
      let y0 = ry1, y1 = ry0, sx = 0, n = 0;
      for (let y = ry0; y < ry1; y++) for (let x = x0; x < x1; x++) if (ink(x, y)) {
        y0 = Math.min(y0, y); y1 = Math.max(y1, y + 1); sx += x; n++;
      }
      // The centre of the ink, not of the box: a tail streaming back or a
      // lunging head would swing a box centre around.
      frames.push({ row: ri, x0, x1, y0, y1, ax: sx / Math.max(1, n) });
    }
  });

  const idleH = frames.filter((f) => f.row === 0).map((f) => f.y1 - f.y0).sort((a, b) => a - b);
  const scale = HEIGHT_PX / idleH[idleH.length >> 1];
  let left = 0, right = 0, up = 0;
  for (const f of frames) {
    left = Math.max(left, (f.ax - f.x0) * scale);
    right = Math.max(right, (f.x1 - f.ax) * scale);
    up = Math.max(up, (f.y1 - f.y0) * scale);
  }
  const anchorX = Math.ceil(left) + 4;
  const cellW = anchorX + Math.ceil(right) + 4, cellH = Math.ceil(up) + 8, baseY = cellH - 4;

  const src = sharp(data, { raw: info });
  const layers = [];
  for (const [i, f] of frames.entries()) {
    const fw = Math.max(1, Math.round((f.x1 - f.x0) * scale)), fh = Math.max(1, Math.round((f.y1 - f.y0) * scale));
    const buf = await src.clone().extract({ left: f.x0, top: f.y0, width: f.x1 - f.x0, height: f.y1 - f.y0 })
      .resize(fw, fh).png().toBuffer();
    const rise = Math.min(RISE[name]?.[ROWS[f.row]]?.[i % COLS] || 0, baseY - fh);
    layers.push({ input: buf, left: (i % COLS) * cellW + Math.round(anchorX - (f.ax - f.x0) * scale), top: f.row * cellH + baseY - fh - rise });
  }
  const png = await sharp({ create: { width: cellW * COLS, height: cellH * ROWS.length, channels: 4, background: { r: 0, g: 0, b: 0, alpha: 0 } } })
    .composite(layers).png().toBuffer();
  await sharp(png).webp({ quality: 88, alphaQuality: 95 }).toFile(path.join(outDir, name + '.webp'));
  fs.writeFileSync(path.join(outDir, name + '.json'), JSON.stringify({ cellW, cellH, anchorX, baseY, cols: COLS, rows: ROWS, height: HEIGHT_PX, idle: IDLE[name] || [0, 1, 2, 3] }));
  if (preview) {
    const lines = [];
    for (let r = 0; r < ROWS.length; r++) for (let c = 0; c < COLS; c++) {
      lines.push(`<rect x="${c * cellW + 0.5}" y="${r * cellH + 0.5}" width="${cellW - 1}" height="${cellH - 1}" fill="none" stroke="#555"/>`);
      lines.push(`<line x1="${c * cellW}" x2="${(c + 1) * cellW}" y1="${r * cellH + baseY}" y2="${r * cellH + baseY}" stroke="#e44"/>`);
      lines.push(`<line x1="${c * cellW + anchorX}" x2="${c * cellW + anchorX}" y1="${r * cellH}" y2="${(r + 1) * cellH}" stroke="#4a4"/>`);
    }
    const W = cellW * COLS, H = cellH * ROWS.length;
    await sharp({ create: { width: W, height: H, channels: 4, background: '#2a2622' } })
      .composite([{ input: png }, { input: Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}">${lines.join('')}</svg>`) }])
      .png().toFile(path.join(preview, 'pv_' + name + '.png'));
  }
  console.log(name, `${cellW}x${cellH} cells, scale ${scale.toFixed(3)}`);
}

(async () => {
  let n = 0;
  for (const f of fs.readdirSync(inDir)) {
    const m = /^(beast_[a-z]+(?:_[12])?|boss_[A-Za-z]+)\.png$/.exec(f);
    if (!m || (only && !only.split(',').includes(m[1]))) continue;
    try { await cut(m[1]); n++; } catch (e) { console.error(e.message); process.exitCode = 1; }
  }
  if (!n && !process.exitCode) console.log('no art_in/beast_<look>.png or boss_<id>.png found');
})();
