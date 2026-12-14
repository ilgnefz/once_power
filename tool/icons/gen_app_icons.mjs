// 生成 macOS 的 AppIcon 七张图，以及 Linux 打包用的 256 PNG。
//
// 两个来源不一样，不能混用：
// - macOS 用 tool/icons/app_icon_1024.png：这张四周留了约 100px（图形占 824），
//   是 Apple 的图标网格 —— macOS 不会替你裁 squircle，留白和圆角必须画在图里。
// - Linux 用 assets/images/logo.png（512，满幅铺满）：桌面环境按方形铺开，
//   带留白会在 Dock 里显小一圈。缩到 256 是因为 fastforge 的 linux 打包器把同一个
//   文件同时塞进 hicolor 的 128 和 256 两个目录，256 在两边都不算离谱。
//
// 用法：node tool/icons/gen_app_icons.mjs
import { mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import sharp from 'sharp';

const ROOT = fileURLToPath(new URL('../..', import.meta.url));
const MACOS_SRC = join(ROOT, 'tool/icons/app_icon_1024.png');
const MACOS_DIR = join(ROOT, 'macos/Runner/Assets.xcassets/AppIcon.appiconset');
const LINUX_SRC = join(ROOT, 'assets/images/logo.png');
const LINUX_DIR = join(ROOT, 'linux/packaging/icons');

// 与 AppIcon.appiconset/Contents.json 引用的文件名一一对应：
// 16 的 2x 用 32，128 的 2x 用 256，512 的 2x 用 1024。
const MACOS_SIZES = [16, 32, 64, 128, 256, 512, 1024];

// 图标是纯色卡片 + 描边闪电，缩放用 lanczos3 比默认的双线性锐利；
// 都从 1024 直接缩到目标尺寸，不要一级一级缩，累积误差会让小尺寸发糊。
async function resize(src, size, out) {
  await sharp(src)
    .resize(size, size, { kernel: sharp.kernel.lanczos3 })
    .png({ compressionLevel: 9 })
    .toFile(out);
  return out;
}

for (const size of MACOS_SIZES) {
  const out = join(MACOS_DIR, `app_icon_${size}.png`);
  await resize(MACOS_SRC, size, out);
  console.log(`macos  ${size}x${size}  ->  ${out.slice(ROOT.length)}`);
}

mkdirSync(LINUX_DIR, { recursive: true });
const linuxOut = join(LINUX_DIR, 'logo_256.png');
await resize(LINUX_SRC, 256, linuxOut);
console.log(`linux  256x256  ->  ${linuxOut.slice(ROOT.length)}`);
