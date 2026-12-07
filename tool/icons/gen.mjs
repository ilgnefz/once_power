// 把 assets/icons/*.svg 生成 assets/fonts/app_icons.ttf 和对应的 Dart 常量。
//
// 为什么要自己拍平 SVG：这些图标有 rect / circle / g / transform / 非 24 的
// viewBox，第三方 svg→font 工具会丢 transform、按每张图各自的高度归一化，
// 结果字形会变形。这里统一做「viewBox → 24 设计框 → 1000 单位 em」的映射，
// 画进图标字体后和 SvgPicture 的显示位置完全一致。
//
// 另外有 6 个图标是纯描边（stroke-width，fill=none），字体里没有"描边"这个
// 概念，直接取路径只剩中线。这几个先用 resvg 按 2000px 栅格化，再用 potrace
// 矢量化成填充轮廓，然后走同一条映射。
//
// 用法：node tool/icons/gen.mjs
// 校验：node tool/icons/verify.mjs（用 resvg 把字体字形和原 SVG 都栅格化比对）

import { readdirSync, readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { basename, join } from 'node:path';
import { DOMParser } from '@xmldom/xmldom';
import { Resvg } from '@resvg/resvg-js';
import potrace from 'potrace';
import svgpath from 'svgpath';
import svg2ttf from 'svg2ttf';

const ROOT = 'E:/Workspace/Desktop/once_power';
const SRC = join(ROOT, 'assets/icons');
const TTF = join(ROOT, 'assets/fonts/app_icons.ttf');
const DART = join(ROOT, 'lib/constant/icon_data.dart');

const DESIGN = 24; // 图标设计框
const EM = 1000; // 字体 em

const mul = (m, n) => [
  m[0] * n[0] + m[2] * n[1],
  m[1] * n[0] + m[3] * n[1],
  m[0] * n[2] + m[2] * n[3],
  m[1] * n[2] + m[3] * n[3],
  m[0] * n[4] + m[2] * n[5] + m[4],
  m[1] * n[4] + m[3] * n[5] + m[5],
];

function parseTransform(str) {
  let m = [1, 0, 0, 1, 0, 0];
  const re = /(matrix|translate|scale|rotate)\s*\(([^)]*)\)/g;
  let hit;
  while ((hit = re.exec(str))) {
    const v = hit[2].split(/[\s,]+/).filter(Boolean).map(Number);
    const name = hit[1];
    if (name === 'matrix') m = mul(m, v);
    else if (name === 'translate') m = mul(m, [1, 0, 0, 1, v[0], v[1] ?? 0]);
    else if (name === 'scale') m = mul(m, [v[0], 0, 0, v[1] ?? v[0], 0, 0]);
    else if (name === 'rotate') {
      const a = (v[0] * Math.PI) / 180;
      const cos = Math.cos(a), sin = Math.sin(a);
      let r = [cos, sin, -sin, cos, 0, 0];
      if (v.length === 3) {
        const back = [1, 0, 0, 1, -v[1], -v[2]];
        r = mul(mul([1, 0, 0, 1, v[1], v[2]], r), back);
      }
      m = mul(m, r);
    }
  }
  return m;
}

const num = (el, name, def = 0) => {
  const v = el.getAttribute(name);
  return v == null || v === '' ? def : parseFloat(v);
};

function rectPath(el) {
  const x = num(el, 'x'), y = num(el, 'y');
  const w = num(el, 'width'), h = num(el, 'height');
  let rx = num(el, 'rx', -1), ry = num(el, 'ry', -1);
  if (rx < 0 && ry < 0) return `M${x} ${y}H${x + w}V${y + h}H${x}Z`;
  if (rx < 0) rx = ry;
  if (ry < 0) ry = rx;
  rx = Math.min(rx, w / 2);
  ry = Math.min(ry, h / 2);
  return (
    `M${x + rx} ${y}H${x + w - rx}A${rx} ${ry} 0 0 1 ${x + w} ${y + ry}` +
    `V${y + h - ry}A${rx} ${ry} 0 0 1 ${x + w - rx} ${y + h}` +
    `H${x + rx}A${rx} ${ry} 0 0 1 ${x} ${y + h - ry}` +
    `V${y + ry}A${rx} ${ry} 0 0 1 ${x + rx} ${y}Z`
  );
}

function ellipsePath(cx, cy, rx, ry) {
  return (
    `M${cx - rx} ${cy}A${rx} ${ry} 0 0 0 ${cx + rx} ${cy}` +
    `A${rx} ${ry} 0 0 0 ${cx - rx} ${cy}Z`
  );
}

function polyPath(el, close) {
  const pts = (el.getAttribute('points') || '')
    .trim()
    .split(/[\s,]+/)
    .filter(Boolean)
    .map(Number);
  if (pts.length < 4) return '';
  let d = `M${pts[0]} ${pts[1]}`;
  for (let i = 2; i < pts.length; i += 2) d += `L${pts[i]} ${pts[i + 1]}`;
  return close ? `${d}Z` : d;
}

/// 收集所有可见图形，统一成 24 设计框里的路径。
function flatten(svgText) {
  const doc = new DOMParser().parseFromString(svgText, 'text/xml');
  const root = doc.documentElement;

  const vb = (root.getAttribute('viewBox') || '')
    .trim()
    .split(/[\s,]+/)
    .filter(Boolean)
    .map(Number);
  const vbX = vb.length === 4 ? vb[0] : 0;
  const vbY = vb.length === 4 ? vb[1] : 0;
  const vbW = vb.length === 4 ? vb[2] : num(root, 'width', DESIGN);
  const vbH = vb.length === 4 ? vb[3] : num(root, 'height', DESIGN);
  // 非等比时按 xMidYMid meet 处理，保持图形不变形。
  const k = Math.min(DESIGN / vbW, DESIGN / vbH);
  const box = [
    k, 0, 0, k,
    (DESIGN - vbW * k) / 2 - vbX * k,
    (DESIGN - vbH * k) / 2 - vbY * k,
  ];

  const out = [];
  const walk = (el, m) => {
    if (el.nodeType !== 1) return;
    const tag = (el.tagName || '').toLowerCase();
    if (tag === 'defs' || tag === 'clippath' || tag === 'title' || tag === 'desc') return;
    const t = el.getAttribute('transform');
    const next = t ? mul(m, parseTransform(t)) : m;

    if (tag === 'svg' || tag === 'g') {
      for (let n = el.firstChild; n; n = n.nextSibling) walk(n, next);
      return;
    }

    const fill = (el.getAttribute('fill') || '').toLowerCase();
    // 白底矩形是给设计稿垫的底色，转成字形会变成一个实心方块。
    if (fill === 'white' || fill === '#fff' || fill === '#ffffff') return;
    if (el.getAttribute('display') === 'none' || el.getAttribute('visibility') === 'hidden') return;

    let d = '';
    if (tag === 'path') d = el.getAttribute('d') || '';
    else if (tag === 'rect') d = rectPath(el);
    else if (tag === 'circle') {
      const r = num(el, 'r');
      d = ellipsePath(num(el, 'cx'), num(el, 'cy'), r, r);
    } else if (tag === 'ellipse') {
      d = ellipsePath(num(el, 'cx'), num(el, 'cy'), num(el, 'rx'), num(el, 'ry'));
    } else if (tag === 'polygon') d = polyPath(el, true);
    else if (tag === 'polyline') d = polyPath(el, false);
    if (!d) return;

    out.push(svgpath(d).abs().matrix(next).toString());
  };

  walk(root, box);
  return out.join('');
}

/// 24 设计框（y 向下）→ 字体 em（y 向上，基线在 0）。
const s = EM / DESIGN;
const toEm = [s, 0, 0, -s, 0, EM];

const camel = (n) => n.replace(/-([a-z0-9])/g, (_, c) => c.toUpperCase());
const reserved = { case: 'cases' };

const files = readdirSync(SRC).filter((f) => f.endsWith('.svg')).sort();

// logo 是双色插画（浅色底卡 + 紫色卡 + 白色闪电），压成单色字形会丢掉底卡。
// 它在标题栏只出现一次，留 SVG 直接渲染更忠实。
const SKIP = new Set(['logo.svg']);

/// 统一走「高分辨率栅格化 + potrace 矢量化」：
/// - 描边图标（6 个）没有填充轮廓，直接取路径只剩中线；
/// - evenodd 填充的图标（如警告、自动运行）把重叠区域挖空，字体只有 nonzero
///   填充规则，直接搬路径会把该挖的地方填实。
/// 栅格化之后再矢量化，等于让渲染器先决定"哪里是黑的"，两种情形一次解决。
/// 2000px 下与原图的差异在 0.3% 量级（逐像素比对），20px 显示看不出来。
async function traceToFill(svgText) {
  // 必须铺白底：potrace 读的是亮度，透明像素会被当成黑色。
  const png = new Resvg(svgText, {
    fitTo: { mode: 'width', value: 2000 },
    background: '#ffffff',
  })
    .render()
    .asPng();
  return new Promise((resolve, reject) =>
    potrace.trace(Buffer.from(png), { threshold: 200, turdSize: 2 }, (err, svg) =>
      err ? reject(err) : resolve(String(svg)),
    ),
  );
}

/// 把每个轮廓的曲线采样成折线，用于包含关系判断。
function contourPoints(segs) {
  const pts = [];
  let cur = [segs[0][1], segs[0][2]];
  pts.push(cur);
  const at = (t, p0, p1, p2, p3) => {
    const u = 1 - t;
    return [
      u * u * u * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t * t * t * p3[0],
      u * u * u * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t * t * t * p3[1],
    ];
  };
  for (const s of segs.slice(1)) {
    if (s[0] === 'C') {
      const c1 = [s[1], s[2]], c2 = [s[3], s[4]], to = [s[5], s[6]];
      for (let i = 1; i <= 8; i++) pts.push(at(i / 8, cur, c1, c2, to));
      cur = to;
    } else if (s[0] === 'L') {
      cur = [s[1], s[2]];
      pts.push(cur);
    }
  }
  return pts;
}

const inside = (poly, p) => {
  let hit = false;
  for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    const [xi, yi] = poly[i], [xj, yj] = poly[j];
    if (yi > p[1] !== yj > p[1] && p[0] < ((xj - xi) * (p[1] - yi)) / (yj - yi) + xi) hit = !hit;
  }
  return hit;
};

/// potrace 输出的轮廓方向全都一致（它靠 evenodd 表现镂空），而字体只有
/// nonzero 填充规则。这里按嵌套深度把奇数层的轮廓反向，nonzero 的结果就和
/// 原来的 evenodd 一致。
function fixWinding(d) {
  const segs = svgpath(d).abs().segments;
  const contours = [];
  let cur = null;
  for (const s of segs) {
    if (s[0] === 'M') {
      if (cur) contours.push(cur);
      cur = [s];
    } else if (s[0] === 'Z') {
      if (cur) contours.push(cur);
      cur = null;
    } else if (cur) cur.push(s);
  }
  if (cur) contours.push(cur);
  if (contours.length < 2) return d;

  const polys = contours.map(contourPoints);
  const depth = polys.map((poly, i) =>
    polys.reduce((n, other, j) => (i === j ? n : n + (inside(other, poly[0]) ? 1 : 0)), 0),
  );

  return contours
    .map((segsOf, i) => (depth[i] % 2 === 0 ? segsOf : reverseContour(segsOf)))
    .map((segsOf) =>
      segsOf
        .map((s) => s.map((v) => (typeof v === 'number' ? +v.toFixed(2) : v)).join(' '))
        .join(''),
    )
    .join('');
}

function reverseContour(segs) {
  const parts = [];
  let cur = [segs[0][1], segs[0][2]];
  for (const s of segs.slice(1)) {
    if (s[0] === 'C') {
      parts.push({ t: 'C', from: cur, c1: [s[1], s[2]], c2: [s[3], s[4]], to: [s[5], s[6]] });
      cur = [s[5], s[6]];
    } else if (s[0] === 'L') {
      parts.push({ t: 'L', from: cur, to: [s[1], s[2]] });
      cur = [s[1], s[2]];
    }
  }
  const end = parts.length ? parts[parts.length - 1].to : cur;
  let out = [['M', end[0], end[1]]];
  for (let i = parts.length - 1; i >= 0; i--) {
    const p = parts[i];
    if (p.t === 'L') out.push(['L', p.from[0], p.from[1]]);
    else out.push(['C', p.c2[0], p.c2[1], p.c1[0], p.c1[1], p.from[0], p.from[1]]);
  }
  out.push(['Z']);
  return out;
}

const glyphs = [];
for (const f of files) {
  if (SKIP.has(f)) continue;
  const name = basename(f, '.svg');
  const dart = camel(name);
  const flat = fixWinding(flatten(await traceToFill(readFileSync(join(SRC, f), 'utf8'))));
  // 不要用 svgpath 的 round()：它对 H/V 段的处理有 bug，会把数字变成字符串。
  const d = svgpath(flat).matrix(toEm).toString();
  glyphs.push({ name, dart: reserved[dart] ?? dart, code: 0xe001 + glyphs.length, d });
}

const svgFont =
  '<svg xmlns="http://www.w3.org/2000/svg"><defs>' +
  `<font id="AppIcons" horiz-adv-x="${EM}">` +
  `<font-face font-family="AppIcons" units-per-em="${EM}" ascent="${EM}" descent="0"/>` +
  '<missing-glyph horiz-adv-x="0"/>' +
  glyphs
    .map(
      (g) =>
        `<glyph glyph-name="${g.name}" unicode="&#x${g.code.toString(16)};" horiz-adv-x="${EM}" d="${g.d}"/>`,
    )
    .join('') +
  '</font></defs></svg>';

mkdirSync(join(ROOT, 'assets/fonts'), { recursive: true });
const ttf = svg2ttf(svgFont, { description: 'once_power icons', version: '1.0' });
writeFileSync(TTF, Buffer.from(ttf.buffer));

const consts = glyphs
  .map((g) => `  static const IconData ${g.dart} = IconData(0x${g.code.toString(16)}, fontFamily: 'AppIcons');`)
  .join('\n');
const entries = glyphs
  .map((g) => `  'assets/icons/${g.name}.svg': AppIconsData.${g.dart},`)
  .join('\n');

writeFileSync(
  DART,
  `// GENERATED by tool/icons/gen.mjs — 不要手改。
// 源：assets/icons/*.svg，字体：assets/fonts/app_icons.ttf。
import 'package:flutter/widgets.dart' show IconData;

class AppIconsData {
  const AppIconsData._();

${consts}
}

/// 图标 SVG 的资源路径 → 字体字形。
const Map<String, IconData> appIconsByPath = <String, IconData>{
${entries}
};
`,
);

console.log(`glyphs: ${glyphs.length}, ttf: ${ttf.buffer.length} bytes`);
