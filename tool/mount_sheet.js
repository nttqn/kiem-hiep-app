// Cuts a ChatGPT mount sprite sheet into an even game sheet.
//
// In:  art_in/mount_<id>.png — 2 rows (idle, run) of 4 figures each, side
//      view, head facing right, an empty saddle on the back (see
//      tool/art_prompts_mount.md). Figures are found by the empty bands
//      between them, as tool/hero_sheet.js does.
// Out: assets/art/mount/mount_<id>.webp + .json — every frame in an equal
//      cell, feet on one baseline, the saddle on the anchor column; `seat`
//      is each frame's saddle height above the baseline (the rider sits
//      there and so bobs with the run).
//
// node tool/mount_sheet.js <project root> [preview dir] [only names]
// (sharp must be resolvable, e.g. NODE_PATH=<dir with node_modules>)
const sharp = require('sharp');
const path = require('path');
const fs = require('fs');
const { keyBackground, bands } = require('./hero_sheet.js');

const root = process.argv[2];
const preview = process.argv[3];
const only = process.argv[4];
const inDir = path.join(root, 'art_in');
const outDir = path.join(root, 'assets', 'art', 'mount');
fs.mkdirSync(outDir, { recursive: true });

const ROWS = ['idle', 'run'];
const COLS = 4;
/// Saddle height above the hooves of a standing mount in the output, pixels.
const SEAT_PX = 120;

/// Per sheet: where the saddle is when the legs' centre misses it, as a
/// shift of the seat column in fractions of the figure's width (+ = toward
/// the head), and of the seat height in output pixels (+ = higher).
const SEAT_FIX = {};

async function cut(name) {
  const { data, info } = await sharp(path.join(inDir, name + '.png')).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  const w = info.width, h = info.height;
  keyBackground(data, w, h);
  let mid = 0;
  for (let i = 3; i < data.length; i += 4) if (data[i] > 50 && data[i] < 200) mid++;
  const haze = mid / (w * h) > 0.1;
  const lo = haze ? 170 : 60, hi = haze ? 240 : 220;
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

  const fix = SEAT_FIX[name] || {};
  const frames = []; // {row, x0, x1, y0, y1, ax, top}
  rows.forEach(([ry0, ry1], ri) => {
    const colCount = new Array(w).fill(0);
    for (let y = ry0; y < ry1; y++) for (let x = 0; x < w; x++) if (ink(x, y)) colCount[x]++;
    const cols = bands(colCount, w * 0.012, COLS);
    if (cols.length !== COLS) throw new Error(`${name}: row ${ROWS[ri]} has ${cols.length} figures, need ${COLS}`);
    for (const [x0, x1] of cols) {
      let y0 = ry1, y1 = ry0;
      for (let y = ry0; y < ry1; y++) for (let x = x0; x < x1; x++) if (ink(x, y)) { y0 = Math.min(y0, y); y1 = Math.max(y1, y + 1); }
      // Saddle column = centre of the legs (ink in the bottom 30 %), between
      // the front and the hind legs.
      let sx = 0, n = 0;
      for (let y = Math.round(y1 - (y1 - y0) * 0.3); y < y1; y++) for (let x = x0; x < x1; x++) if (ink(x, y)) { sx += x; n++; }
      const ax = (n ? sx / n : (x0 + x1) / 2) + (fix.dx || 0) * (x1 - x0);
      // Saddle top = the median top of the ink round that column.
      const tops = [];
      const half = Math.max(2, Math.round((x1 - x0) * 0.04));
      for (let x = Math.round(ax) - half; x <= Math.round(ax) + half; x++) {
        if (x < x0 || x >= x1) continue;
        for (let y = y0; y < y1; y++) if (ink(x, y)) { tops.push(y); break; }
      }
      tops.sort((a, b) => a - b);
      frames.push({ row: ri, x0, x1, y0, y1, ax, top: tops.length ? tops[tops.length >> 1] : y0 });
    }
  });

  // Scale from the standing frames' median saddle height.
  const idleSeat = frames.filter((f) => f.row === 0).map((f) => f.y1 - f.top).sort((a, b) => a - b);
  const scale = SEAT_PX / idleSeat[idleSeat.length >> 1];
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
  const seat = [];
  for (const [i, f] of frames.entries()) {
    const fw = Math.max(1, Math.round((f.x1 - f.x0) * scale)), fh = Math.max(1, Math.round((f.y1 - f.y0) * scale));
    const buf = await src.clone().extract({ left: f.x0, top: f.y0, width: f.x1 - f.x0, height: f.y1 - f.y0 })
      .resize(fw, fh).png().toBuffer();
    const col = i % COLS;
    layers.push({ input: buf, left: col * cellW + Math.round(anchorX - (f.ax - f.x0) * scale), top: f.row * cellH + baseY - fh });
    seat.push(Math.round((f.y1 - f.top) * scale + (fix.dy || 0)));
  }
  const sheet = sharp({ create: { width: cellW * COLS, height: cellH * ROWS.length, channels: 4, background: { r: 0, g: 0, b: 0, alpha: 0 } } })
    .composite(layers);
  const png = await sheet.png().toBuffer();
  await sharp(png).webp({ quality: 88, alphaQuality: 95 }).toFile(path.join(outDir, name + '.webp'));
  const meta = { cellW, cellH, anchorX, baseY, cols: COLS, rows: ROWS, seat };
  fs.writeFileSync(path.join(outDir, name + '.json'), JSON.stringify(meta));
  if (preview) {
    // Cell borders, baseline (red), saddle column (green), seat (blue).
    const lines = [];
    for (let r = 0; r < ROWS.length; r++) for (let c = 0; c < COLS; c++) {
      const sy = r * cellH + baseY - seat[r * COLS + c];
      lines.push(`<rect x="${c * cellW + 0.5}" y="${r * cellH + 0.5}" width="${cellW - 1}" height="${cellH - 1}" fill="none" stroke="#555"/>`);
      lines.push(`<line x1="${c * cellW}" x2="${(c + 1) * cellW}" y1="${r * cellH + baseY}" y2="${r * cellH + baseY}" stroke="#e44"/>`);
      lines.push(`<line x1="${c * cellW + anchorX}" x2="${c * cellW + anchorX}" y1="${r * cellH}" y2="${(r + 1) * cellH}" stroke="#4a4"/>`);
      lines.push(`<line x1="${c * cellW + anchorX - 30}" x2="${c * cellW + anchorX + 30}" y1="${sy}" y2="${sy}" stroke="#4af" stroke-width="2"/>`);
    }
    const W = cellW * COLS, H = cellH * ROWS.length;
    const guide = Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}">${lines.join('')}</svg>`);
    await sharp({ create: { width: W, height: H, channels: 4, background: '#2a2622' } })
      .composite([{ input: png }, { input: guide }]).png().toFile(path.join(preview, 'pv_' + name + '.png'));
  }
  console.log(name, `${cellW}x${cellH} cells, scale ${scale.toFixed(3)}, seat ${seat.join(',')}`);
}

(async () => {
  let n = 0;
  for (const f of fs.readdirSync(inDir)) {
    const m = /^(mount_[a-z_]+)\.png$/.exec(f);
    if (!m || (only && !only.split(',').includes(m[1]))) continue;
    try { await cut(m[1]); n++; } catch (e) { console.error(e.message); process.exitCode = 1; }
  }
  if (!n && !process.exitCode) console.log('no art_in/mount_<id>.png found');
})();
