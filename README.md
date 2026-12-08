# once_power

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## 图标字体

界面图标不直接用 `SvgPicture` 渲染，而是在构建期编译成一个图标字体，运行时走
`Icon`。原因：每个 SVG 都要异步加载、逐帧把矢量路径栅格化，54 个图标在首帧能吃掉
约 490ms，并且会先画出空白占位再补帧；字体的字形由引擎启动时一次性加载、只往共享
字形图集里栅格化一次，首帧就是完整的。

图标字体由 `tool/icons` 生成，**它是构建期工具，不参与 App 运行，也不会打进安装包**。

### 产物

| 产物 | 位置 | 说明 |
| --- | --- | --- |
| `app_icons.ttf` | `assets/fonts/` | 在 `pubspec.yaml` 里声明为 `AppIcons` 字体族 |
| `icon_data.dart` | `lib/constant/` | `AppIconsData` 常量 + `appIconsByPath` 路径映射，生成物，勿手改 |

运行时链路：`BaseIcon(svg: ...)` 拿资源路径查 `appIconsByPath`，命中就返回 `Icon`，
没命中回落 `SvgPicture`。所以调用点不需要关心图标来自字体还是 SVG。

### 首次准备

需要 Node.js（本机 v22）和 npm。

```bash
cd tool/icons
npm install
```

`node_modules/` 已在 `.gitignore` 里，换机器时重装即可。

### 日常命令

```bash
cd tool/icons
npm run gen      # assets/icons/*.svg → app_icons.ttf + icon_data.dart
npm run verify   # 字形与原 SVG 逐像素比对，出报告和对比图
```

`verify` 会打印每个图标的差异比例（正常 0.1%~1.9%），末尾给最大值与均值，并生成
`build/icon_font/diff.png`：每格左侧是原 SVG，右侧是字体字形，扫一眼就能看出哪个坏。

### 修改已有图标

1. 用 Inkscape / Figma 编辑 `assets/icons/xxx.svg`，保持文件名不变；
2. `npm run gen`；
3. `npm run verify`，检查 `build/icon_font/diff.png` 中对应的一格；
4. 完全重启 App。

不需要改动任何 Dart 文件。

### 新增图标

路径常量类是手写的，生成器不管它，所以比改图标多一步：

1. 把 `new-icon.svg` 放进 `assets/icons/`，文件名用小写 kebab-case；
2. 在 `lib/constant/icon.dart` 中加一行
   `static const String newIcon = '${basePath}new-icon.svg';`；
3. `npm run gen`，自动生成 `AppIconsData.newIcon` 与映射条目；
4. 用 `BaseIcon(svg: AppIcons.newIcon)` 调用。

生成器会自动把文件名转成驼峰常量名。

### 默认特例

- `logo.svg` 在 `SKIP` 名单里。它是双色插画（浅紫底卡 + 白色闪电），压成单色字形会
  丢掉底卡，因此始终留在 SVG 路径。
- `case.svg` 的常量名被重映射为 `cases`，因为 `case` 是 Dart 关键字。

### 为什么不能换第三方工具导出

IcoMoon、iconfont、Fantasticon 这类工具都是「SVG 路径直转字形」，不处理两件事，而这
两件恰好是本项目绕不开的：

- **描边转填充**：6 个纯描边图标（`cycle`、`trash`、`ruler`、`screenshot`、`today`、
  `file-up`）直转只剩一条中线，形状差 60%~76%；
- **evenodd 转 nonzero**：一批图标靠 `fill-rule="evenodd"` 挖孔（`warning` 的感叹号、
  `auto-run` 的开口），字体只有 nonzero 规则，孔会被填成实心。

`gen.mjs` 的做法是先用 resvg 按 2000px 白底栅格化，再用 potrace 矢量化成填充轮廓，
最后按轮廓嵌套深度修正绕向。这也是 `verify` 的意义：确认这一步没有把形状改坏。

### 已知限制

- `gen.mjs` 与 `verify.mjs` 都把项目根硬编码为 `E:/Workspace/Desktop/once_power`，
  换路径或在新机器上 clone 后需要修改这一行。
- 字形码位按文件名排序后的序号分配（`0xe001 + i`），增删图标会让后续标号整体漂移，
  `icon_data.dart` 会整份重写：可以正常编译，但 git diff 较大。
- 字体在应用启动时加载，修改后需完全重启；热重载不会重新读取 ttf。
