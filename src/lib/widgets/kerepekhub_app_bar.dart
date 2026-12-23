import 'package:flutter/material.dart';

class KerepekHubAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String screenName;
  final List<Widget>? actions;
  final Widget? leading;
  final PreferredSizeWidget? bottom;
  final bool centerTitle;
  final bool automaticallyImplyLeading;

  const KerepekHubAppBar({
    super.key,
    required this.screenName,
    this.actions,
    this.leading,
    this.bottom,
    this.centerTitle = false,
    this.automaticallyImplyLeading = true,
  });

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 1),
      );

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: const Color(0xFF222222),
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: centerTitle,
      automaticallyImplyLeading: automaticallyImplyLeading,
      leading: leading,
      titleSpacing: leading == null ? 16 : 0,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/kerepekhub_logo_font.png',
            height: 24,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Text(
              'KerepekHub',
              style: TextStyle(
                color: Color(0xFF222222),
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ),
          if (screenName.isNotEmpty) ...[
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                screenName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF222222),
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: actions,
      bottom: bottom ??
          PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(color: const Color(0xFFEEEEEE), height: 1),
          ),
    );
  }
}