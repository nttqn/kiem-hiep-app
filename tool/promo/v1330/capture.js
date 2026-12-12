// Records gameplay scenes at 1920x1080 (game slowed SLOW x, frame times
// divided back) and logs sound cues. node capture.js <outDir> <scene|all>
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const SLOW = 6;
// [query, the day faked for the boss on duty]
const D = '2026-12-12';
const G = 'pts=500&cs=6&pets=all&evo=1&ult=1&mount=none&span=330';
const B = 'cs=6&pets=all&evo=1&mount=none&span=390&camx=105';
const scenes = {
  a_fire: ['screen=mvfight&f=4&level=99&sect=3&gold=hoa&pet=kylin&' + G, D],
  b_kim: ['screen=mvfight&f=2&level=99&sect=0&pet=tiger&' + G, D],
  c_thuy: ['screen=mvfight&f=3&level=99&sect=2&female=1&pet=crane&' + G, D],
  d_tho: ['screen=mvfight&f=6&level=99&sect=4&pet=turtle&' + G, D],
  e_dragon: ['screen=wboss&level=99&sect=4&gold=tho&pet=turtle&ult=1&' + B, '2026-12-15'],
  // Bạo Vũ Lê Hoa alone, no venom clouds over it.
  j_moc: ['screen=wboss&level=99&sect=1&female=1&gold=moc&pet=dragon&off=0,1,2,6&' + B, '2026-12-16'],
  g_gold: ['screen=gboss&level=99&sect=2&female=1&gold=thuy&pet=fox&ult=1&' + B, '2026-12-13'],
  h_mount: ['screen=mvfight&f=7&level=99&sect=3&female=1&pet=kylin&' + G.replace('none', 'kylan'), D],
  i_mount: ['screen=mvfight&f=1&level=99&sect=2&pet=fox&' + G.replace('none', 'tienhac'), D],
};
const SECS = 9;

(async () => {
  const [out, which] = process.argv.slice(2);
  const browser = await chromium.launch({ args: ['--force-device-scale-factor=2'] });
  const ctx = await browser.newContext({ viewport: { width: 960, height: 540 }, deviceScaleFactor: 2 });
  for (const [name, [q, day]] of Object.entries(scenes)) {
    if (which !== 'all' && !which.split(',').includes(name)) continue;
    const dir = path.join(out, name);
    fs.rmSync(dir, { recursive: true, force: true });
    fs.mkdirSync(dir, { recursive: true });
    const page = await ctx.newPage();
    // No lite-mode offer (headless is slow), and the day's boss.
    await page.addInitScript(() => localStorage.setItem('flutter.lite_offered', 'true'));
    await page.addInitScript((off) => {
      const D = Date;
      globalThis.Date = class extends D {
        constructor(...a) { if (a.length) super(...a); else super(D.now() + off); }
        static now() { return D.now() + off; }
      };
    }, Date.parse(day + 'T12:05:00+07:00') - Date.now());
    let recording = false;
    let t0 = 0;
    const sfx = [];
    page.on('console', (m) => {
      const t = m.text();
      if (recording && t.startsWith('SFX ')) sfx.push({ t: (Date.now() - t0) / 1000 / SLOW, cue: t.slice(4).trim() });
    });
    await page.goto(`http://localhost:8765/?${q}&slow=${SLOW}&hud=0&sfx=1&nocache=${Date.now()}`);
    await page.waitForTimeout(4200 + 200 * SLOW);
    const cdp = await ctx.newCDPSession(page);
    await cdp.send('Emulation.setDeviceMetricsOverride', { width: 960, height: 540, deviceScaleFactor: 2, mobile: false });
    const frames = [];
    cdp.on('Page.screencastFrame', async (f) => {
      const now = Date.now();
      if (!recording) { recording = true; t0 = now; }
      frames.push({ t: now, data: f.data });
      try { await cdp.send('Page.screencastFrameAck', { sessionId: f.sessionId }); } catch (_) {}
    });
    await cdp.send('Page.startScreencast', { format: 'jpeg', quality: 92, maxWidth: 1920, maxHeight: 1080 });
    await page.waitForTimeout(SECS * 1000 * SLOW);
    await cdp.send('Page.stopScreencast');
    recording = false;
    let list = 'ffconcat version 1.0\n';
    frames.forEach((f, i) => {
      const file = `f${String(i).padStart(5, '0')}.jpg`;
      fs.writeFileSync(path.join(dir, file), Buffer.from(f.data, 'base64'));
      const next = frames[i + 1];
      list += `file ${file}\nduration ${(((next ? next.t - f.t : 33) / 1000) / SLOW).toFixed(4)}\n`;
    });
    fs.writeFileSync(path.join(dir, 'list.txt'), list);
    fs.writeFileSync(path.join(dir, 'sfx.json'), JSON.stringify(sfx));
    const span = (frames[frames.length - 1].t - frames[0].t) / 1000 / SLOW;
    console.log(name, frames.length, 'frames,', (frames.length / span).toFixed(1), 'fps,', sfx.length, 'sound cues');
    await page.close();
  }
  await browser.close();
})();
