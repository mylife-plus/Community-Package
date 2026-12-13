import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/community_icons.dart';
import '../theme/refresh_style.dart';

/// Sizes shared by the Violation popup (Settings-10) and the blocked
/// popup, which is built in the same style.
abstract final class ViolationPopupMetrics {
  /// Octagon icon of the title and the first field (Figma's 20×22).
  static const iconSize = Size(20, 22);
  static const titleIconGap = 8.0;
}

/// The octagon "!" of the Violation popup, in the theme's error colour,
/// at 3:1 or more on the popup (WCAG 1.4.11).
class ViolationIcon extends StatelessWidget {
  const ViolationIcon({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = RefreshColors.readable(scheme.error, scheme.onSurface, RefreshColors.sheet(context), 3);
    return SvgPicture.asset(
      CommunityIcons.violation,
      package: CommunityIcons.package,
      width: ViolationPopupMetrics.iconSize.width,
      height: ViolationPopupMetrics.iconSize.height,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

/// The octagon and [title] at the refreshed title size, centred, as in the
/// Violation popup. A long title (the notice popup in Spanish on a small
/// phone) wraps to a second line.
class ViolationTitle extends StatelessWidget {
  const ViolationTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: ViolationPopupMetrics.iconSize.height),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const ViolationIcon(),
          const SizedBox(width: ViolationPopupMetrics.titleIconGap),
          Flexible(
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: RefreshTokens.title(context),
            ),
          ),
        ],
      ),
    );
  }
}
