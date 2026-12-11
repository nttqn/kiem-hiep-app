// Cuts a ChatGPT mount sprite sheet into an even game sheet.
//
// In:  art_in/ride_<id>.png — 2 rows (idle, run) of 4 figures each, side
//      view, head facing right, an empty saddle on the back (see
//      tool/art_prompts_mount.md). Figures are found by the empty bands
//      between them, as tool/hero_sheet.js does.
// Out: assets/art/mount/ride_<id>.webp + .json — every frame in an equal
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
/// Share of a run frame's rise kept (see cut).
const BOB = 0.35;

/// Per sheet, when the saddle is found wrong: where along the back to look
/// ([from]..[to], fractions of the figure's width from the tail end), a
/// shift of the seat column ([dx], fraction, + = toward the head) and of
/// the seat height ([dy], output pixels, + = higher).
/// Or [at]: the seat marked by hand, see cut. [size]: drawn this much
/// bigger in the game (its seat and rider higher).
const SEAT_FIX = {
  // Between the humps, not the dip before the neck; the humps make the
  // seat high for the body, so the camel is drawn a size up.
  ride_bachda: { from: 0.25, to: 0.5, size: 1.15 },
  ride_bachma: { from: 0.4 }, // a long tail, then the cantle: the dip behind it is no seat
  ride_nau_o: { from: 0.4 },
  ride_thanloc_tuyet: { at: [0.5, 0.41] },
  // Mane, flames or antlers over the saddle: marked by hand.
  ride_cuusac: { at: [0.52, 0.45] },
  ride_longma: { at: [0.52, 0.47] },
  ride_kylan: { at: [0.51, 0.46] },
  ride_huyenminh: { at: [0.53, 0.44] },
};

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

  // A ngoại hình (ride_<mount>_<skin>) is its mount redrawn: the same fix.
  const fix = SEAT_FIX[name] || SEAT_FIX[name.replace(/_[a-z]+$/, '')] || {};
  const frames = []; // {row, x0, x1, y0, y1, ax, top}
  rows.forEach(([ry0, ry1], ri) => {
    const colCount = new Array(w).fill(0);
    for (let y = ry0; y < ry1; y++) for (let x = 0; x < w; x++) if (ink(x, y)) colCount[x]++;
    const cols = bands(colCount, w * 0.012, COLS);
    if (cols.length !== COLS) throw new Error(`${name}: row ${ROWS[ri]} has ${cols.length} figures, need ${COLS}`);
    for (const [x0, x1] of cols) {
      let y0 = ry1, y1 = ry0;
      for (let y = ry0; y < ry1; y++) for (let x = x0; x < x1; x++) if (ink(x, y)) { y0 = Math.min(y0, y); y1 = Math.max(y1, y + 1); }
      // Saddle = the dip in the top outline along the back, between a
      // bedroll or cantle behind and the neck and mane in front.
      const fw = x1 - x0;
      // The top of solid ink: thin strokes above (antlers sweeping back,
      // loose hair) are skipped.
      const solid = Math.max(3, Math.round((y1 - y0) * 0.05));
      const topAt = (x) => {
        for (let y = y0, run = 0; y < y1; y++) {
          run = ink(x, y) ? run + 1 : 0;
          if (run >= solid) return y - solid + 1;
        }
        return y1;
      };
      const raw = [];
      for (let x = x0; x < x1; x++) raw.push(topAt(x));
      const prof = raw.map((_, i) => { const win = raw.slice(Math.max(0, i - 2), i + 3).sort((p, q) => p - q); return win[win.length >> 1]; });
      // Looked for in [from]..[to] of the figure's width (a tail hanging low
      // pulls the legs' centre back, so not from there).
      const lo = Math.round(fw * (fix.from ?? 0.25)), hi = Math.round(fw * (fix.to ?? 0.65));
      // The deepest valley: both sides within an eighth of the width rise
      // above it (a rump has only the tail, falling, behind it).
      const span = Math.round(fw * 0.13);
      let best = -1, bestDepth = -Infinity;
      for (let i = lo; i < hi; i++) {
        let l = Infinity, r = Infinity;
        for (let j = Math.max(0, i - span); j < i; j++) l = Math.min(l, prof[j]);
        for (let j = i + 1; j <= Math.min(fw - 1, i + span); j++) r = Math.min(r, prof[j]);
        const depth = prof[i] - Math.max(l, r);
        if (depth > bestDepth + 1) { bestDepth = depth; best = i; }
      }
      let a0 = best, a1 = best;
      while (a0 > lo && prof[a0 - 1] >= prof[best] - 3) a0--;
      while (a1 < hi - 1 && prof[a1 + 1] >= prof[best] - 3) a1++;
      const ax = x0 + (a0 + a1) / 2 + (fix.dx || 0) * fw;
      const top = prof[best];
      frames.push({ row: ri, x0, x1, y0, y1, ax, top });
    }
  });

  // A mane flowing back or a flying bedroll can hide the dip: the
  // standing frame whose dip is lowest (for its height) shows the saddle
  // best; every other frame finds its saddle by matching that frame's
  // saddle and blanket (a patch round its seat).
  // A sheet whose mane or antlers cover the saddle has it marked by hand
  // ([at]: in the first standing frame, fractions of its box).
  if (fix.at) {
    const f = frames[0];
    f.ax = f.x0 + fix.at[0] * (f.x1 - f.x0);
    f.top = f.y0 + fix.at[1] * (f.y1 - f.y0);
  }
  const ref = fix.at ? frames[0] : frames.filter((f) => f.row === 0)
    .reduce((a, b) => ((b.y1 - b.top) / (b.y1 - b.y0) < (a.y1 - a.top) / (a.y1 - a.y0) ? b : a));
  if (preview) {
    // The first standing frame with a 10 % grid, for marking [at].
    const f = frames[0], fw = f.x1 - f.x0, fh = f.y1 - f.y0;
    const g = [];
    for (let i = 1; i < 10; i++) {
      g.push(`<line x1="${fw * i / 10}" x2="${fw * i / 10}" y1="0" y2="${fh}" stroke="#0ff" stroke-opacity="0.6"/>`);
      g.push(`<line y1="${fh * i / 10}" y2="${fh * i / 10}" x1="0" x2="${fw}" stroke="#0ff" stroke-opacity="0.6"/>`);
    }
    await sharp(data, { raw: info }).extract({ left: f.x0, top: f.y0, width: fw, height: fh })
      .composite([{ input: Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${fw}" height="${fh}">${g.join('')}</svg>`) }])
      .flatten({ background: '#2a2622' }).png().toFile(path.join(preview, 'grid_' + name + '.png'));
  }
  const rw = ref.x1 - ref.x0, rh = ref.y1 - ref.y0;
  const px0 = Math.round(ref.ax - rw * 0.12), px1 = Math.round(ref.ax + rw * 0.12);
  const py0 = Math.round(ref.top - rh * 0.03), py1 = Math.round(ref.top + rh * 0.22);
  const patch = [];
  for (let y = py0; y < py1; y += 2) for (let x = px0; x < px1; x += 2) {
    const i = (y * w + x) * 4;
    if (data[i + 3] > 200) patch.push([x - px0, y - py0, data[i], data[i + 1], data[i + 2]]);
  }
  const score = (ox, oy, cap) => {
    let sum = 0;
    for (const [dx, dy, r, g, b] of patch) {
      const x = ox + dx, y = oy + dy;
      const i = (y * w + x) * 4;
      sum += x < 0 || y < 0 || x >= w || y >= h || data[i + 3] < 128 ? 400 : Math.abs(data[i] - r) + Math.abs(data[i + 1] - g) + Math.abs(data[i + 2] - b);
      if (sum > cap) return sum;
    }
    return sum;
  };
  for (const f of frames) {
    if (f === ref) continue;
    let best = Infinity, bx = 0, by = 0;
    const search = (xa, xb, ya, yb, step) => {
      for (let oy = ya; oy <= yb; oy += step) for (let ox = xa; ox <= xb; ox += step) {
        const sc = score(ox, oy, best);
        if (sc < best) { best = sc; bx = ox; by = oy; }
      }
    };
    search(f.x0, f.x1 - (px1 - px0), f.y0, Math.round(f.y0 + (f.y1 - f.y0) * 0.6), 4);
    search(bx - 4, bx + 4, by - 4, by + 4, 1);
    f.ax = bx + (ref.ax - px0) + (fix.dx || 0) * (f.x1 - f.x0);
    f.top = by + (ref.top - py0);
  }

  // Scale from the standing frames' median saddle height.
  const idleSeat = frames.filter((f) => f.row === 0).map((f) => f.y1 - f.top).sort((a, b) => a - b);
  const seat0 = idleSeat[idleSeat.length >> 1];
  const scale = SEAT_PX / seat0;
  // A gallop frame with every hoof off the ground would throw the whole
  // body (and the rider) up by a fifth of its height: keep [BOB] of that,
  // the frame drawn lower, its hooves under the baseline.
  for (const f of frames) f.sink = f.row === 1 ? Math.max(0, (f.y1 - f.top) - seat0) * (1 - BOB) : 0;
  let left = 0, right = 0, up = 0, down = 0;
  for (const f of frames) {
    left = Math.max(left, (f.ax - f.x0) * scale);
    right = Math.max(right, (f.x1 - f.ax) * scale);
    up = Math.max(up, (f.y1 - f.y0 - f.sink) * scale);
    down = Math.max(down, f.sink * scale);
  }
  const anchorX = Math.ceil(left) + 4;
  const cellW = anchorX + Math.ceil(right) + 4, cellH = Math.ceil(up + down) + 8, baseY = cellH - 4 - Math.ceil(down);

  const src = sharp(data, { raw: info });
  const layers = [];
  const seat = [];
  for (const [i, f] of frames.entries()) {
    const fw = Math.max(1, Math.round((f.x1 - f.x0) * scale)), fh = Math.max(1, Math.round((f.y1 - f.y0) * scale));
    const buf = await src.clone().extract({ left: f.x0, top: f.y0, width: f.x1 - f.x0, height: f.y1 - f.y0 })
      .resize(fw, fh).png().toBuffer();
    const col = i % COLS;
    layers.push({ input: buf, left: col * cellW + Math.round(anchorX - (f.ax - f.x0) * scale), top: f.row * cellH + baseY - fh + Math.round(f.sink * scale) });
    seat.push(Math.round((f.y1 - f.top - f.sink) * scale + (fix.dy || 0)));
  }
  const sheet = sharp({ create: { width: cellW * COLS, height: cellH * ROWS.length, channels: 4, background: { r: 0, g: 0, b: 0, alpha: 0 } } })
    .composite(layers);
  const png = await sheet.png().toBuffer();
  await sharp(png).webp({ quality: 88, alphaQuality: 95 }).toFile(path.join(outDir, name + '.webp'));
  const meta = { cellW, cellH, anchorX, baseY, cols: COLS, rows: ROWS, seat, size: fix.size || 1 };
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
    const m = /^(ride_[a-z_]+)\.png$/.exec(f);
    if (!m || (only && !only.split(',').includes(m[1]))) continue;
    try { await cut(m[1]); n++; } catch (e) { console.error(e.message); process.exitCode = 1; }
  }
  if (!n && !process.exitCode) console.log('no art_in/ride_<id>.png found');
})();
