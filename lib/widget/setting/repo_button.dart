import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/svg.dart';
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
        child: SvgPicture.asset(
          widget.icon,
          height: 24,
          width: 24,
          colorFilter: isHover
              ? null
              : ColorFilter.mode(
                  Theme.of(context).iconTheme.color!,
                  BlendMode.srcIn,
                ),
        ),
      ),
    );
  }
}
