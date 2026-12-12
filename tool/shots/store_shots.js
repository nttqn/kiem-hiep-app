// Store screenshots for every Play Store and App Store size, landscape,
// from the dev entry. NODE_PATH must point at a Playwright install; the dev
// build must be served on :8765:
//   flutter build web --release -t lib/dev_entry.dart -o build/webdev
//   node tool/shots/serve.js build/webdev 8765
//   node tool/shots/store_shots.js [deviceName|all] [shotPrefix,...]
// LANG_SHOT=zh_Hant shoots that language into store/<LANG>/<device>/; PORT overrides 8765.
//
// Battles are the same in every run: seed= fixes the fight, frz= stops it
// at that second (the banners fade meanwhile), and the third field sets the
// date, which picks the day's boss.
const fs = require('fs');
const { chromium } = require('playwright');

// Logical viewport x device scale = the pixel size each store asks for.
const devices = [
  ['phone', 960, 540, 2], // Play phone 1920x1080
  ['tablet-7in', 960, 600, 2], // Play 7" tablet 1920x1200
  ['tablet-10in', 1280, 800, 2], // Play 10" tablet 2560x1600
  ['iphone-6.3in', 874, 402, 3], // App Store 6.1"/6.3" iPhone (Dynamic Island) 2622x1206
  // 13" iPad 2752x2064, drawn larger than the device's 1376x1032 points:
  // at true size the panels sat mostly empty with tiny text.
  ['ipad-13in', 1032, 774, 8 / 3],
];

const hero = 'level=99&cs=6&pets=all&seed=7';
const shots = [
  ['01-boss-hoang-kim', `screen=gboss&${hero}&sect=2&female=1&gold=thuy&mount=tienhac&pet=fox&frz=4.7&camx=110`, '2026-12-13'],
  ['02-boss-the-gioi', `screen=wboss&${hero}&sect=4&gold=tho&mount=bachho&pet=turtle&frz=3.9&camx=110`, '2026-12-15'],
  ['03-hoa-ky-lan', `screen=wboss&${hero}&sect=1&female=1&gold=moc&mount=thanloc&pet=dragon&frz=4.2&camx=110`, '2026-12-16'],
  ['04-tuyet-ky', `screen=gboss&${hero}&sect=3&gold=hoa&mount=longma&pet=kylin&frz=2.8&camx=150`, '2026-12-12'],
  ['05-chon-phai', 'screen=create'],
  ['06-linh-thu', 'screen=pets&level=90&sect=3&pets=all'],
  ['07-thu-cuoi', 'screen=mounts&level=90&sect=3&mount=all'],
  ['08-hiep-khach', 'screen=comp&level=80&sect=1&comp=all'],
  ['09-loi-dai', 'screen=arena&level=99&sect=4&cs=6'],
  ['10-tui-do', 'screen=items&level=60&sect=1&herbs=12&tbdmaps=3&dao=5'],
];

const lang = process.env.LANG_SHOT || "";
const heroName = { en: 'Linh', zh_Hant: '小俠', ko: '소협' }[lang];
const port = process.env.PORT || 8765;
const outRoot = lang ? `store/${lang}` : "store";

(async () => {
  const onlyDevice = process.argv[2];
  const onlyShot = process.argv[3];
  // CHROME=<chrome.exe> when the installed Playwright has no matching browser.
  const browser = await chromium.launch(process.env.CHROME ? { executablePath: process.env.CHROME } : {});
  for (const [dev, w, h, dpr] of devices) {
    if (onlyDevice && onlyDevice !== 'all' && dev !== onlyDevice) continue;
    fs.mkdirSync(`${outRoot}/${dev}`, { recursive: true });
    const ctx = await browser.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: dpr });
    for (const [name, q, day] of shots) {
      if (onlyShot && !onlyShot.split(',').some((s) => name.startsWith(s))) continue;
      const page = await ctx.newPage();
      if (day) {
        await page.addInitScript((off) => {
          const D = Date;
          globalThis.Date = class extends D {
            constructor(...a) { if (a.length) super(...a); else super(D.now() + off); }
            static now() { return D.now() + off; }
          };
        }, Date.parse(`${day}T12:05:00+07:00`) - Date.now());
      }
      await page.goto(`http://localhost:${port}/?${q}${lang ? `&lang=${lang}&name=${encodeURIComponent(heroName)}` : ""}&nocache=${Date.now()}`);
      await page.waitForTimeout(q.includes('frz=') ? 22000 : 6000);
      await page.screenshot({ path: `${outRoot}/${dev}/${name}.png` });
      await page.close();
    }
    await ctx.close();
    console.log(dev, `${Math.round(w * dpr)}x${Math.round(h * dpr)}`);
  }
  await browser.close();
})();
