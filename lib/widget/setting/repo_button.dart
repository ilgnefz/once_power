import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/widget/base/icon.dart';
import 'package:url_launcher/url_launcher.dart';

class RepoButton extends StatefulWidget {
  const RepoButton({super.key, required this.icon, required this.url});

  final String icon;
  final String url;

  @override
  State<RepoButton> createState() => _RepoButtonState();
}

class _RepoButtonState extends State<RepoButton> {
  bool isHover = false;

  // 悬停时露出品牌色。这两个图标已经打进 AppIcons 字体（gen.mjs 会把它们转成
  // 字形），运行时不再读 assets/icons/*.svg —— 那些源文件不进安装包，之前这里用
  // SvgPicture.asset 直接读路径，结果就是设置页最底部两个图标空白。
  static const Color _giteeRed = Color(0xFFC71D23);
  static const Color _githubBlack = Color(0xFF181717);

  Color _brandColor(BuildContext context) {
    if (widget.icon == AppIcons.gitee) return _giteeRed;
    // GitHub 标识是纯黑，深色主题下得反过来用白色，否则跟背景糊在一起。
    return Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : _githubBlack;
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onHover: (_) => setState(() => isHover = true),
      onExit: (_) => setState(() => isHover = false),
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        onTap: () async => await launchUrl(Uri.parse(widget.url)),
        child: BaseIcon(
          svg: widget.icon,
          size: 24,
          color: isHover ? _brandColor(context) : null,
        ),
      ),
    );
  }
}
