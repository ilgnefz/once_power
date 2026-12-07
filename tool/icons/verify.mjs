// 校验 assets/fonts/app_icons.ttf 的字形与 assets/icons/*.svg 是否一致。
// 用 resvg 把两者都栅格化（原图保留 evenodd 填充规则，字形走 nonzero），
// 以墨迹包围盒对齐后统计不一致像素比例，并输出并排对比图。
//
// 用法：node tool/icons/verify.mjs

import { readdirSync, readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { basename, join } from 'node:path';
import { Resvg } from '@resvg/resvg-js';
import opentype from 'opentype.js';
import { PNG } from 'pngjs';

const ROOT = 'E:/Workspace/Desktop/once_power';
const SRC = join(ROOT, 'assets/icons');
const TTF = join(ROOT, 'assets/fonts/app_icons.ttf');
const SIZE = 480;

const files = readdirSync(SRC).filter((f) => f.endsWith('.svg')).sort();
const buf = readFileSync(TTF);
const font = opentype.parse(buf.buffer.slice(buf.byteOffset, buf.byteOffset + buf.byteLength));

function raster(svg, width) {
  const png = new Resvg(svg, { fitTo: { mode: 'width', value: width } }).render().asPng();
  const p = PNG.sync.read(png);
  const mask = new Uint8Array(p.width * p.height);
  for (let i = 0; i < p.width * p.height; i++) mask[i] = p.data[i * 4 + 3] > 127 ? 1 : 0;
  return { w: p.width, h: p.height, mask };
}

function bbox(m) {
  let x0 = m.w, y0 = m.h, x1 = -1, y1 = -1;
  for (let y = 0; y < m.h; y++)
    for (let x = 0; x < m.w; x++)
      if (m.mask[y * m.w + x]) {
        if (x < x0) x0 = x;
        if (y < y0) y0 = y;
        if (x > x1) x1 = x;
        if (y > y1) y1 = y;
      }
  return x1 < 0 ? { x: 0, y: 0, w: 0, h: 0 } : { x: x0, y: y0, w: x1 - x0 + 1, h: y1 - y0 + 1 };
}

const at = (m, x, y) => x >= 0 && y >= 0 && x < m.w && y < m.h && m.mask[y * m.w + x] === 1;

function diff(a, b) {
  const ba = bbox(a), bb = bbox(b);
  const W = Math.max(ba.w, bb.w) + 2, H = Math.max(ba.h, bb.h) + 2;
  let bad = 0, all = 0;
  for (let y = 0; y < H; y++)
    for (let x = 0; x < W; x++) {
      const pa = at(a, ba.x + x, ba.y + y);
      const pb = at(b, bb.x + x, bb.y + y);
      if (pa || pb) all++;
      if (pa !== pb) bad++;
    }
  return { ratio: all ? bad / all : 0, ba, bb };
}

const results = [];
const glyphByName = new Map();
for (let i = 0; i < font.glyphs.length; i++) {
  const g = font.glyphs.get(i);
  if (g.name && g.name !== '.notdef') glyphByName.set(g.name, g);
}

for (const f of files) {
  const name = basename(f, '.svg');
  const glyph = glyphByName.get(name);
  const a = raster(readFileSync(join(SRC, f), 'utf8'), SIZE);

  // 字形按 em = SIZE 渲染，设计框占满 em。
  const b = glyph
    ? raster(
        `<svg xmlns="http://www.w3.org/2000/svg" width="${SIZE + 100}" height="${SIZE}"><path d="${glyph
          .getPath(0, SIZE, SIZE)
          .toPathData(3)}" fill="black"/></svg>`,
        SIZE + 100,
      )
    : null;

  results.push(
    glyph ? { name, ...diff(a, b), a, b } : { name, ratio: 1, ba: bbox(a), bb: { w: 0, h: 0 }, a, b: a },
  );
}

results.sort((x, y) => y.ratio - x.ratio);
const report = results
  .map(
    (r) =>
      `${(r.ratio * 100).toFixed(1).padStart(5)}%  ${r.name.padEnd(16)} svg ${r.ba.w}x${r.ba.h}  font ${r.bb.w}x${r.bb.h}`,
  )
  .join('\n');
console.log(report);

const outDir = join(ROOT, 'build/icon_font');
mkdirSync(outDir, { recursive: true });
writeFileSync(join(outDir, 'diff.txt'), report);

// 并排对比图：每格 200x100，左 SVG、右字体。
const CELL = 100, COLS = 8;
const rows = Math.ceil(results.length / COLS);
const sheet = new PNG({ width: CELL * 2 * COLS, height: CELL * rows });
sheet.data.fill(255);
const put = (mask, dx, dy) => {
  const bb = bbox(mask);
  const k = Math.max(bb.w, bb.h) / (CELL - 12);
  for (let y = 0; y < CELL - 12; y++)
    for (let x = 0; x < CELL - 12; x++) {
      const sx = bb.x + Math.floor(x * k + (bb.w - bb.w) / 2);
      const sy = bb.y + Math.floor(y * k + (bb.h - bb.h) / 2);
      if (sx >= mask.w || sy >= mask.h || !at(mask, sx, sy)) continue;
      const px = 6 + dx + x, py = 6 + dy + y;
      const o = (py * sheet.width + px) * 4;
      sheet.data[o] = sheet.data[o + 1] = sheet.data[o + 2] = 0;
      sheet.data[o + 3] = 255;
    }
};
results.forEach((r, i) => {
  const cx = (i % COLS) * CELL * 2, cy = Math.floor(i / COLS) * CELL;
  put(r.a, cx, cy);
  put(r.b, cx + CELL, cy);
});
writeFileSync(join(outDir, 'diff.png'), PNG.sync.write(sheet));
console.log(`\n对比图：${join(outDir, 'diff.png')}`);
