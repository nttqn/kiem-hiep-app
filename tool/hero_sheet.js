// Cuts a ChatGPT hero sprite sheet into an even game sheet.
//
// In:  art_in/hero_<hanh>_<m|f>.png  — 3 rows (idle, run, attack) of
//      4 poses each, facing right, on a transparent or plain/checkered
//      background. The grid does not need to be exact: figures are found
//      by the empty bands between them.
//      art_in/hero_<hanh>_<m|f>_ride.png — 2 rows (seated, seated attack).
//      art_in/hero_<hanh>_<m|f>[_gold]_act.png — 2 rows: casting a skill
//      (its first pose upright, idle height: it sets the scale), then hit
//      ×2, falling, lying.
// Out: assets/art/hero/hero_<hanh>_<m|f>.webp + .json — every frame in an
//      equal cell, feet on one baseline, body centred on the anchor.
//
// node tool/hero_sheet.js <project root> [preview dir] [only names]
// (sharp must be resolvable, e.g. NODE_PATH=<dir with node_modules>)
const sharp = require('sharp');
const path = require('path');
const fs = require('fs');

const root = process.argv[2];
const preview = process.argv[3];
const only = process.argv[4];
const inDir = path.join(root, 'art_in');
const outDir = path.join(root, 'assets', 'art', 'hero');
if (require.main === module) fs.mkdirSync(outDir, { recursive: true });

/// Rows by sheet: the standing sheet, a riding sheet (`hero_<k>_ride`:
/// seated on an unseen mount, then a seated attack), or the extra poses
/// of a standing one (`_act`).
const rowsFor = (name) => name.endsWith('_ride') ? ['ride', 'rideAttack'] : name.endsWith('_act') ? ['cast', 'hurt'] : ['idle', 'run', 'attack'];
const COLS = 4;
/// Height of a standing (idle) body in the output, pixels.
const BODY_H = 180;
// Sheets whose idle height counts something above the head (Kim's gold
// halo): the body is this much smaller than the height says, so scale up.
const TALL_EXTRA = { hero_kim_m_gold: 1.1, hero_kim_m_gold_ride: 1.1, hero_kim_m_gold_act: 1.1, hero_kim_f_gold: 1.1, hero_kim_f_gold_ride: 1.1, hero_kim_f_gold_act: 1.1 };

/// Makes the background transparent when ChatGPT painted one in: pixels
/// joined to the border that look like the border colour or a light
/// grey checkerboard are cleared.
function keyBackground(data, w, h) {
  let opaqueEdge = 0, edge = 0;
  for (let x = 0; x < w; x++) for (const y of [0, h - 1]) { edge++; if (data[(y * w + x) * 4 + 3] > 200) opaqueEdge++; }
  if (opaqueEdge < edge * 0.5) return; // already transparent
  const px = (i) => [data[i], data[i + 1], data[i + 2]];
  const corners = [0, (w - 1), (h - 1) * w, h * w - 1].map((p) => px(p * 4));
  const near = (c, d) => Math.abs(c[0] - d[0]) + Math.abs(c[1] - d[1]) + Math.abs(c[2] - d[2]) < 40;
  const checker = (c) => Math.max(c[0], c[1], c[2]) - Math.min(c[0], c[1], c[2]) < 12 && c[0] > 185;
  const isBg = (i) => { const c = px(i * 4); return checker(c) || corners.some((k) => near(c, k)); };
  const seen = new Uint8Array(w * h);
  const stack = [];
  for (let x = 0; x < w; x++) stack.push(x, (h - 1) * w + x);
  for (let y = 0; y < h; y++) stack.push(y * w, y * w + w - 1);
  while (stack.length) {
    const p = stack.pop();
    if (seen[p] || !isBg(p)) continue;
    seen[p] = 1;
    data[p * 4 + 3] = 0;
    const x = p % w, y = (p / w) | 0;
    if (x > 0) stack.push(p - 1);
    if (x < w - 1) stack.push(p + 1);
    if (y > 0) stack.push(p - w);
    if (y < h - 1) stack.push(p + w);
  }
}

/// Which pixels are the sect's robe, by hue (degrees), saturation and value
/// (0..1): an outfit (ngoại trang) recolours them in the game.
const ROBE = {
  hoa: { h: [345, 14], s: [0.55, 1], v: [0.4, 1] },
  // The staff head is the robe's gold: [weapon] drops it.
  kim: { h: [27, 42], s: [0.6, 1], v: [0.5, 1], weapon: { R: 3, minShare: 0.05, front: 0.28, top: 0.8, back: 0.48, darkL: 132 } },
  moc: { h: [42, 125], s: [0.12, 0.85], v: [0.1, 0.72] },
  // White robe; pale skin is a warm near-white, kept out by [not].
  // The steel blade is the robe's white: [weapon] drops it.
  thuy: { h: [0, 360], s: [0, 0.14], v: [0.72, 1], not: { h: [0, 70], s: [0.04, 1], v: [0, 1] }, weapon: { R: 1, minShare: 0.01, front: 0.45, elong: 6.5, top: 0.62, ground: { up: 0.3, fill: 0.22, L: 236, fallRow: 'hurt', fallUp: 0.22 } } },
  tho: { h: [36, 62], s: [0.35, 1], v: [0.45, 1] },
};

/// Hoàng Kim sheets: only the cloth under the gold (red robe, cape, sash),
/// so an outfit recolours that and leaves the armour and weapon gold.
const ROBE_GOLD = {
  // Huyền Thổ gold: the navy robe under the gold.
  tho: { h: [215, 300], s: [0.06, 0.6], v: [0.08, 0.65] },
  // Bích Thủy gold keeps the white robe (and a gold blade): the plain rule.
  thuy: { h: [0, 360], s: [0, 0.26], v: [0.6, 1], not: [{ h: [0, 36], s: [0.05, 1], v: [0, 1] }, { h: [36, 170], s: [0.12, 1], v: [0, 1] }, { h: [250, 360], s: [0.1, 1], v: [0, 1] }], low: 0.6 },
  default: { h: [345, 12], s: [0.55, 1], v: [0.25, 0.85] },
  // Bách Độc gold: the mauve robe under the gold. Its colour is the brown
  // hair's too, so only below the head ([low]: share of the body height
  // above the feet).
  // Behind the body ([lowBack]) only below the waist: long hair hangs there.
  moc: { h: [325, 22], s: [0.15, 0.65], v: [0.15, 0.8], low: 0.56, lowBack: 0.3 },
};

/// Rules for one sheet whose colours came out unlike its sect's others.
const ROBE_SHEET = {
  // Painted a darker olive than the standing sheet: a lower hue, and only
  // below the shoulders, where the brown hair is not.
  hero_moc_m_act: { h: [32, 125], s: [0.15, 0.85], v: [0.1, 0.72], low: 0.62, lowBack: 0.3 },
};

function hsv(r, g, b) {
  r /= 255; g /= 255; b /= 255;
  const mx = Math.max(r, g, b), mn = Math.min(r, g, b), d = mx - mn;
  let h = 0;
  if (d) h = mx === r ? ((g - b) / d) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4;
  return [(h * 60 + 360) % 360, mx ? d / mx : 0, mx];
}

const inRange = (x, [a, b]) => (a <= b ? x >= a && x <= b : x >= a || x <= b);

/// Clears, cell by cell, the parts of a robe mask ([on], 1 = robe) that are
/// the weapon in the robe's colour: parts (pixels within [w.R] of each
/// other) too small next to the cell's biggest ([w.minShare]), centred far
/// in front of the body ([w.front], share of [bodyH] right of the anchor),
/// behind it ([w.back]), above the head ([w.top]), or long and thin like a
/// blade ([w.elong]: long/short axis; a little less far from the body), or
/// darker on average than [w.darkL] (Kim's gold staff head, in any pose),
/// or a thin bright sliver by the ground ([w.ground]: below up, sparser in
/// its box than fill, brighter than L: Thủy's dropped sword; in the row
/// [fallRow], where it lies on the ground, any shape below fallUp).
function dropWeapon(on, lum, W, H, w, cellW, cellH, anchorX, baseY, bodyH, rows = []) {
  const lab = new Int32Array(W * H).fill(-1);
  const keep = new Uint8Array(W * H);
  const R = w.R || 2;
  for (let y0 = 0; y0 + cellH <= H; y0 += cellH) for (let x0 = 0; x0 + cellW <= W; x0 += cellW) {
    const parts = [];
    for (let y = y0; y < y0 + cellH; y++) for (let x = x0; x < x0 + cellW; x++) {
      const p = y * W + x;
      if (!on[p] || lab[p] >= 0) continue;
      const px = [p];
      lab[p] = parts.length;
      for (let k = 0; k < px.length; k++) {
        const qx = px[k] % W, qy = (px[k] / W) | 0;
        for (let dy = -R; dy <= R; dy++) for (let dx = -R; dx <= R; dx++) {
          const xx = qx + dx, yy = qy + dy;
          if (xx < x0 || yy < y0 || xx >= x0 + cellW || yy >= y0 + cellH) continue;
          const n = yy * W + xx;
          if (on[n] && lab[n] < 0) { lab[n] = parts.length; px.push(n); }
        }
      }
      parts.push(px);
    }
    const big = Math.max(0, ...parts.map((c) => c.length));
    for (const c of parts) {
      if (c.length < big * (w.minShare || 0)) continue;
      let sx = 0, sy = 0;
      let sl = 0, bx0 = W, bx1 = 0, by0 = H, by1 = 0;
      for (const p of c) {
        const x = p % W, y = (p / W) | 0;
        sx += x; sy += y; sl += lum[p];
        bx0 = Math.min(bx0, x); bx1 = Math.max(bx1, x); by0 = Math.min(by0, y); by1 = Math.max(by1, y);
      }
      if (w.darkL != null && sl / c.length < w.darkL) continue;
      const g = w.ground;
      const gUp = (y0 + baseY - sy / c.length) / bodyH, bright = g && sl / c.length > g.L;
      if (bright && gUp < g.up && c.length / ((bx1 - bx0 + 1) * (by1 - by0 + 1)) < g.fill) continue;
      if (bright && g.fallRow && rows[y0 / cellH] === g.fallRow && gUp < g.fallUp) continue;
      const mx = sx / c.length, my = sy / c.length;
      let a = 0, b = 0, d = 0;
      for (const p of c) { const dx = (p % W) - mx, dy = ((p / W) | 0) - my; a += dx * dx; b += dy * dy; d += dx * dy; }
      a /= c.length; b /= c.length; d /= c.length;
      const half = (a + b) / 2, root = Math.sqrt(Math.max(0, half * half - (a * b - d * d)));
      const el = Math.sqrt((half + root) / Math.max(half - root, 0.25));
      const fx = (mx - x0 - anchorX) / bodyH, up = (y0 + baseY - my) / bodyH;
      if (w.front != null && fx > w.front) continue;
      if (w.back != null && fx < -w.back) continue;
      if (w.top != null && up > w.top) continue;
      if (w.elong != null && (el > w.elong || (el > w.elong * 0.77 && Math.abs(fx) > 0.35))) continue;
      for (const p of c) keep[p] = 1;
    }
  }
  return keep;
}

/// The robe mask of a finished sheet: grey = the pixel's luminance, alpha =
/// robe or not; and the median robe luminance, which the game maps to the
/// outfit's colour.
const ROWS_OF = new Proxy({}, { get: (_, n) => rowsFor(n) });

async function robeMask(png, name, cellW, cellH, anchorX, baseY, bodyH) {
  const hanh = name.split('_')[1];
  const rule = ROBE_SHEET[name] || (name.includes('_gold') ? ROBE_GOLD[hanh] || ROBE_GOLD.default : ROBE[hanh]);
  const { data, info } = await sharp(png).raw().toBuffer({ resolveWithObject: true });
  const out = Buffer.alloc(data.length);
  const lums = [];
  for (let i = 0; i < data.length; i += 4) {
    if (data[i + 3] < 128) continue;
    if (rule.low) {
      const up = baseY - (Math.floor(i / 4 / info.width) % cellH);
      const back = ((i / 4) % info.width) % cellW < anchorX - 4;
      // Falling and lying (an _act sheet's hurt row, poses 3-4): the head
      // and hair are on the left, by the ground, where [low] cannot tell.
      const row = ROWS_OF[name][Math.floor(i / 4 / info.width / cellH)];
      if (row === 'hurt' && Math.floor(((i / 4) % info.width) / cellW) >= 2 && ((i / 4) % info.width) % cellW < anchorX - 0.12 * bodyH) continue;
      if (up > (back && rule.lowBack ? rule.lowBack : rule.low) * bodyH) continue;
    }
    const [h, sat, v] = hsv(data[i], data[i + 1], data[i + 2]);
    if (!inRange(h, rule.h) || !inRange(sat, rule.s) || !inRange(v, rule.v)) continue;
    const nots = rule.not ? [].concat(rule.not) : [];
    if (nots.some((n) => inRange(h, n.h) && inRange(sat, n.s) && inRange(v, n.v))) continue;
    const l = Math.round(0.299 * data[i] + 0.587 * data[i + 1] + 0.114 * data[i + 2]);
    out[i] = out[i + 1] = out[i + 2] = l;
    out[i + 3] = data[i + 3];
    lums.push(l);
  }
  if (rule.weapon) {
    const on = new Uint8Array(info.width * info.height);
    for (let p = 0; p < on.length; p++) on[p] = out[p * 4 + 3] >= 128 ? 1 : 0;
    const lum = new Uint8Array(on.length);
    for (let p = 0; p < on.length; p++) lum[p] = out[p * 4];
    const keep = dropWeapon(on, lum, info.width, info.height, rule.weapon, cellW, cellH, anchorX, baseY, bodyH, rowsFor(name));
    lums.length = 0;
    for (let p = 0; p < on.length; p++) {
      if (!out[p * 4 + 3]) continue;
      if (keep[p]) lums.push(out[p * 4]);
      else out.fill(0, p * 4, p * 4 + 4);
    }
  }
  lums.sort((a, b) => a - b);
  return { mask: await sharp(out, { raw: info }).png().toBuffer(), robeL: lums.length ? lums[lums.length >> 1] : 128, share: lums.length };
}

/// Runs of indices whose count is above 0, merged across gaps < [gap],
/// then joined smallest-first until at most [want] are left.
function bands(counts, gap, want) {
  // Figures packed tight leave gaps of a pixel or two: when merging across
  // [gap] leaves too few bands, try again with narrower gaps.
  for (let g = gap; ; g = Math.floor(g / 2)) {
    const out = bandsAt(counts, g, want);
    if (out.length >= want) return out;
    if (g <= 1) return splitWidest(counts, out, want);
  }
}

/// Two figures that touch (a sword tip on the next one's hair): split the
/// widest band at its thinnest column in the middle half, until [want].
function splitWidest(counts, out, want) {
  out = out.map((r) => [...r]);
  while (out.length < want && out.length) {
    let k = 0;
    for (let i = 1; i < out.length; i++) if (out[i][1] - out[i][0] > out[k][1] - out[k][0]) k = i;
    const [a, b] = out[k];
    let cut = -1;
    for (let i = a + Math.round((b - a) * 0.25); i < a + Math.round((b - a) * 0.75); i++) if (cut < 0 || counts[i] < counts[cut]) cut = i;
    out.splice(k, 1, [a, cut], [cut + 1, b]);
  }
  return out;
}

function bandsAt(counts, gap, want) {
  const runs = [];
  let s = -1;
  for (let i = 0; i <= counts.length; i++) {
    const on = i < counts.length && counts[i] > 0;
    if (on && s < 0) s = i;
    if (!on && s >= 0) { runs.push([s, i]); s = -1; }
  }
  const merged = [];
  for (const r of runs) {
    const last = merged[merged.length - 1];
    if (last && r[0] - last[1] < gap) last[1] = r[1]; else merged.push([...r]);
  }
  // Drop specks (stray sparkles), then join the thinnest into a neighbour.
  let out = merged.filter((r) => r[1] - r[0] > 6);
  while (out.length > want) {
    let k = 0;
    for (let i = 1; i < out.length; i++) if (out[i][1] - out[i][0] < out[k][1] - out[k][0]) k = i;
    const left = k > 0 ? out[k][0] - out[k - 1][1] : Infinity;
    const right = k < out.length - 1 ? out[k + 1][0] - out[k][1] : Infinity;
    const j = left <= right ? k - 1 : k + 1;
    const a = Math.min(j, k);
    out.splice(a, 2, [out[a][0], out[a + 1][1]]);
  }
  return out;
}

async function cut(name) {
  const ROWS = rowsFor(name);
  const { data, info } = await sharp(path.join(inDir, name + '.png')).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  const w = info.width, h = info.height;
  keyBackground(data, w, h);
  // Hard-ish alpha edge, as tool/art.js does for portraits. Some sheets
  // come with a half-transparent white haze around the figures (a quarter
  // of the pixels or so in between): cut those much harder.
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

  const frames = []; // {row, x0, x1, y0, y1, ax}
  rows.forEach(([ry0, ry1], ri) => {
    const colCount = new Array(w).fill(0);
    for (let y = ry0; y < ry1; y++) for (let x = 0; x < w; x++) if (ink(x, y)) colCount[x]++;
    const cols = bands(colCount, w * 0.012, COLS);
    if (cols.length !== COLS) throw new Error(`${name}: row ${ROWS[ri]} has ${cols.length} figures, need ${COLS}`);
    for (const [x0, x1] of cols) {
      let y0 = ry1, y1 = ry0;
      for (let y = ry0; y < ry1; y++) for (let x = x0; x < x1; x++) if (ink(x, y)) { y0 = Math.min(y0, y); y1 = Math.max(y1, y + 1); }
      // Anchor = centre of the legs/feet: ink in the bottom 30 % of the figure.
      let sx = 0, n = 0;
      for (let y = Math.round(y1 - (y1 - y0) * 0.3); y < y1; y++) for (let x = x0; x < x1; x++) if (ink(x, y)) { sx += x; n++; }
      frames.push({ row: ri, x0, x1, y0, y1, ax: n ? sx / n : (x0 + x1) / 2 });
    }
  });

  const idle = frames.filter((f) => f.row === 0).map((f) => f.y1 - f.y0).sort((a, b) => a - b);
  // An _act sheet has no idle row: its first cast pose (upright, as tall
  // as idle) stands for it.
  const first = frames.find((f) => f.row === 0);
  const scale = (BODY_H * (TALL_EXTRA[name] || 1)) / (name.endsWith('_act') ? first.y1 - first.y0 : idle[idle.length >> 1]);
  // Cell size from the widest reach either side of the anchor and the tallest frame.
  let left = 0, right = 0, up = 0;
  for (const f of frames) {
    left = Math.max(left, (f.ax - f.x0) * scale);
    right = Math.max(right, (f.x1 - f.ax) * scale);
    up = Math.max(up, (f.y1 - f.y0) * scale);
  }
  const anchorX = Math.ceil(Math.max(left, right)) + 4;
  const cellW = anchorX * 2, cellH = Math.ceil(up) + 8, baseY = cellH - 4;

  const src = sharp(data, { raw: info });
  const layers = [];
  for (const [i, f] of frames.entries()) {
    const fw = Math.max(1, Math.round((f.x1 - f.x0) * scale)), fh = Math.max(1, Math.round((f.y1 - f.y0) * scale));
    const buf = await src.clone().extract({ left: f.x0, top: f.y0, width: f.x1 - f.x0, height: f.y1 - f.y0 })
      .resize(fw, fh).png().toBuffer();
    const col = i % COLS;
    layers.push({ input: buf, left: col * cellW + Math.round(anchorX - (f.ax - f.x0) * scale), top: f.row * cellH + baseY - fh });
  }
  const sheet = sharp({ create: { width: cellW * COLS, height: cellH * ROWS.length, channels: 4, background: { r: 0, g: 0, b: 0, alpha: 0 } } })
    .composite(layers);
  const png = await sheet.png().toBuffer();
  await sharp(png).webp({ quality: 88, alphaQuality: 95 }).toFile(path.join(outDir, name + '.webp'));
  const { mask, robeL, share } = await robeMask(png, name, cellW, cellH, anchorX, baseY, BODY_H * (TALL_EXTRA[name] || 1));
  // At half size: a soft colour wash needs no detail, and it is a quarter
  // of the sheet's memory on the phone (the game scales it back up).
  await sharp(mask).resize(Math.ceil(cellW * COLS / 2), Math.ceil(cellH * ROWS.length / 2)).webp({ quality: 80, alphaQuality: 80 })
    .toFile(path.join(outDir, name + '_robe.webp'));
  const meta = { cellW, cellH, anchorX, baseY, bodyH: BODY_H, cols: COLS, rows: ROWS, robeL };
  fs.writeFileSync(path.join(outDir, name + '.json'), JSON.stringify(meta));
  if (preview) {
    // Cell borders and baseline/anchor guides on a dark ground.
    const lines = [];
    for (let r = 0; r < ROWS.length; r++) for (let c = 0; c < COLS; c++) {
      lines.push(`<rect x="${c * cellW + 0.5}" y="${r * cellH + 0.5}" width="${cellW - 1}" height="${cellH - 1}" fill="none" stroke="#555"/>`);
      lines.push(`<line x1="${c * cellW}" x2="${(c + 1) * cellW}" y1="${r * cellH + baseY}" y2="${r * cellH + baseY}" stroke="#e44"/>`);
      lines.push(`<line x1="${c * cellW + anchorX}" x2="${c * cellW + anchorX}" y1="${r * cellH}" y2="${(r + 1) * cellH}" stroke="#4a4"/>`);
    }
    const W = cellW * COLS, H = cellH * ROWS.length;
    const guide = Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}">${lines.join('')}</svg>`);
    await sharp({ create: { width: W, height: H, channels: 4, background: '#2a2622' } })
      .composite([{ input: guide }, { input: png }]).png().toFile(path.join(preview, 'pv_' + name + '.png'));
  }
  console.log(name, `${cellW}x${cellH} cells, scale ${scale.toFixed(3)}, robe ${share} px L${robeL}`);
  if (preview) await sharp(mask).png().toFile(path.join(preview, 'robe_' + name + '.png'));
}

module.exports = { keyBackground, bands };

if (require.main === module) (async () => {
  let n = 0;
  for (const f of fs.readdirSync(inDir)) {
    const m = /^(hero_[a-z]+_[mf](?:_gold)?(?:_ride|_act)?)\.png$/.exec(f);
    if (!m || (only && !only.split(',').includes(m[1]))) continue;
    try { await cut(m[1]); n++; } catch (e) { console.error(e.message); process.exitCode = 1; }
  }
  if (!n && !process.exitCode) console.log('no art_in/hero_<hanh>_<m|f>.png found');
})();
