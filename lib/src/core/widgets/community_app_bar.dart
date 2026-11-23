import 'package:flutter/material.dart';

import '../l10n/community_localizations.dart';
import '../navigation/community_navigator.dart';
import '../theme/refresh_style.dart';
import 'refresh_buttons.dart';
import 'emoji_text.dart';

/// Header of every package screen: a rounded back arrow and an emoji
/// title. 56 high for 48 px buttons, the title at 17 SemiBold.
class CommunityAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CommunityAppBar({
    super.key,
    this.emoji,
    this.titleIcon,
    required this.title,
    this.actions,
    this.onBack,
    this.titleColor,
    this.onTitleLongPress,
  });

  /// Before the title: an emoji, or [titleIcon] for screens whose Figma
  /// title has a line icon (My History).
  final String? emoji;
  final IconData? titleIcon;
  final String title;

  /// For example a status colour. Defaults to the app bar's text colour.
  final Color? titleColor;
  final List<Widget>? actions;

  /// Replaces the default back, for screens that ask before leaving.
  final VoidCallback? onBack;

  /// A hidden action on the title, such as the admin login.
  final VoidCallback? onTitleLongPress;

  @override
  Size get preferredSize => const Size.fromHeight(RefreshTokens.headerHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.appBarTheme.foregroundColor ?? theme.colorScheme.onSurface;
    return AppBar(
      toolbarHeight: RefreshTokens.headerHeight,
      centerTitle: true,
      leadingWidth: RefreshTokens.minTarget + 8,
      titleSpacing: 8,
      leading: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: RefreshIconButton(
          tooltip: CommunityLocalizations.of(context).back,
          onPressed: onBack ?? () => CommunityNavigator.back(context),
          color: color,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      title: GestureDetector(
        onLongPress: onTitleLongPress,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (emoji case final emoji?) ...[
              EmojiText(emoji, size: 20),
              const SizedBox(width: 8),
            ],
            if (titleIcon case final icon?) ...[
              Icon(icon, size: RefreshTokens.iconSize, color: titleColor ?? color),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: RefreshTokens.title(context, color: titleColor ?? color),
              ),
            ),
          ],
        ),
      ),
      actions: actions,
    );
  }
}
