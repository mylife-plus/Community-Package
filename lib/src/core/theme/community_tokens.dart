import 'package:flutter/material.dart';

import '../../data/models/feedback_item.dart';

/// Spacing, radius and size tokens from the Figma file.
abstract final class CommunityTokens {
  /// Figma's line height: 20 px for 16 px text, the same ratio at every
  /// size, with the extra space split evenly above and below the glyphs.
  static const lineHeight = 1.25;

  /// Long reading text (privacy notice, Rules) is set looser than Figma's
  /// 1.25, for comfortable reading of whole paragraphs (WCAG 1.4.8:
  /// https://www.w3.org/WAI/WCAG22/Understanding/visual-presentation.html).
  static const readingLineHeight = 1.4;

  static const screenPadding = 6.0;

  /// Behind the edit sheets: black at 70% (Settings-9, -12, -14).
  static const sheetScrim = Color(0xB3000000);

  /// Behind add Cost and add Tip: black at 80% (Settings-20, -22).
  static const addSheetScrim = Color(0xCC000000);
  static const buttonSize = Size(105, 42);
  static const buttonRadius = 5.0;

  /// The sort and filter menus (not in Figma; built like the topic menu).
  static const menuRowPadding = 16.0;
  static const menuTickSize = 20.0;

  /// The New Feedback topic picker, closed and open.
  static const topicPillMinWidth = 176.0;
  static const topicMenuMinWidth = 182.0;

  /// Problem form (Settings-3 and -4): the device boxes share their row in
  /// Figma's widths, 93, 79 and 189.
  static const deviceBoxFlex = (os: 93, app: 79, phone: 189);

  /// Screen picker rows: each level is indented this much more.
  static const screenIndent = 20.0;

  /// Space under a form's buttons on phones without a bottom inset.
  static const actionsBottomGap = 16.0;
}

/// Colours with no matching role in the host theme. The dark values are the
/// Figma values; the light values are darker so they stay readable on white.
class CommunityColors {
  const CommunityColors._({
    required this.statusPlanned,
    required this.statusInProgress,
    required this.statusDone,
    required this.cost,
    required this.reacted,
    required this.cancel,
    required this.admin,
    required this.blockUser,
    required this.unread,
    required this.unreadCount,
    required this.tip,
    required this.link,
  });

  static const _dark = CommunityColors._(
    statusPlanned: Color(0xFF0088FF),
    statusInProgress: Color(0xFFFFCC00),
    statusDone: Color(0xFF00C00D),
    cost: Color(0xFFFF0000),
    reacted: Color(0xFFFF0000),
    cancel: Color(0xFFFF0000),
    admin: Color(0xFF00FFFB),
    blockUser: Color(0xFFFF8400),
    unread: Color(0xFF0088FF),
    unreadCount: Color(0xFF2C9DFF),
    tip: Color(0xFF00C00D),
    link: Color(0xFF0088FF),
  );

  static const _light = CommunityColors._(
    statusPlanned: Color(0xFF0066CC),
    // 4.5:1 on white and on a light grey screen (#9A7400 was 4.3).
    statusInProgress: Color(0xFF876600),
    statusDone: Color(0xFF00850A),
    cost: Color(0xFFD00000),
    reacted: Color(0xFFD00000),
    cancel: Color(0xFFD00000),
    admin: Color(0xFF00838F),
    blockUser: Color(0xFFB35C00),
    unread: Color(0xFF0077E6),
    unreadCount: Color(0xFF0066CC),
    tip: Color(0xFF00850A),
    link: Color(0xFF0066CC),
  );

  static CommunityColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;

  /// The colour of [status] on cards and in the filter.
  Color status(FeedbackStatus status) => switch (status) {
    FeedbackStatus.planned => statusPlanned,
    FeedbackStatus.inProgress => statusInProgress,
    FeedbackStatus.done => statusDone,
  };

  final Color statusPlanned;
  final Color statusInProgress;
  final Color statusDone;
  final Color cost;
  final Color reacted;

  /// The "agree to Rules" link (specs.md: #FF0000 on dark).
  final Color cancel;

  /// The "Admin" label on comments: Figma's #00FFFB on dark (Settings-8),
  /// a darker cyan on light.
  final Color admin;

  /// The person icon of "block User for" in the Violation popup
  /// (Settings-10: #FF8400 on dark, a darker orange on light).
  final Color blockUser;

  /// The unread dot (11×11) and the unread count on rows (specs.md:
  /// #0088FF and #2C9DFF on dark; darker blues on light).
  final Color unread;
  final Color unreadCount;

  /// Tip amounts and totals (specs.md: #00C00D on dark).
  final Color tip;

  /// Text links such as "Show original" (specs.md: links #0088FF on dark;
  /// a darker blue on light).
  final Color link;

  /// A solid grey: [amount] of onSurface over the surface colour. On
  /// Figma's black it gives the exact Figma grey; in light mode the
  /// matching shade on white.
  static Color _grey(BuildContext context, int figmaGrey) {
    final scheme = Theme.of(context).colorScheme;
    return Color.alphaBlend(scheme.onSurface.withValues(alpha: figmaGrey / 0xFF), scheme.surface);
  }

  /// Light mode only: [color] mixed over the surface at [alpha], or at
  /// just enough more for a contrast of [ratio] against both the surface
  /// and the screen background. Dark mode keeps Figma's mix. WCAG 1.4.3
  /// (text 4.5:1) and 1.4.11 (field borders 3:1):
  /// https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html
  /// https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html


  /// The device line on Problem cards: Figma's #BABABA.
  static Color deviceLine(BuildContext context) => _grey(context, 0xBA);
}
