import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/community_icons.dart';

/// Sizes of the Violation popup, measured on Settings-10 (2x export,
/// halved). Shared with the blocked popup, which is built in the same style.
abstract final class ViolationPopupMetrics {
  /// Popup to the screen's sides.
  static const screenInset = 7.0;
  /// The bottom is Figma's 27 minus [buttonTapPadding].
  static const padding = EdgeInsets.fromLTRB(15, 18, 15, 27 - buttonTapPadding);

  /// Octagon icon of the title and the first field.
  static const iconSize = Size(20, 22);
  static const personSize = Size(19, 22);
  static const titleIconGap = 9.0;
  static const titleFontSize = 18.0;

  /// Settings-10: the field boxes have r5 corners and a #404040 border.
  static const fieldRadius = 5.0;

  /// Title row to the first field.
  static const titleGap = 17.5;
  static const fieldHeight = 45.0;
  static const fieldGap = 8.5;
  static const fieldFontSize = 16.0;

  /// Field's left edge to its text; to the octagon and to the person icon.
  static const fieldTextLeft = 54.0;
  static const octagonLeft = 12.0;
  static const personLeft = 16.5;
  static const fieldRight = 16.5;

  /// Last field to the buttons, and between the two buttons.
  /// Figma's 28.5 to the visible button, minus [buttonTapPadding].
  static const buttonsGap = 28.5 - buttonTapPadding;

  /// The clear band above and below a 42 px button: buttons keep a 48 px
  /// tap area (MaterialTapTargetSize.padded, the default; kMinInteractiveDimension).
  static const buttonTapPadding = (48 - 42) / 2;
  static const buttonSpacing = 64.0;
}

/// The octagon "!" of the Violation popup, in the theme's error colour.
class ViolationIcon extends StatelessWidget {
  const ViolationIcon({super.key});

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    CommunityIcons.violation,
    package: CommunityIcons.package,
    width: ViolationPopupMetrics.iconSize.width,
    height: ViolationPopupMetrics.iconSize.height,
    colorFilter: ColorFilter.mode(Theme.of(context).colorScheme.error, BlendMode.srcIn),
  );
}

/// The octagon and [title], centred, as in the Violation popup.
class ViolationTitle extends StatelessWidget {
  const ViolationTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: ViolationPopupMetrics.titleFontSize,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
