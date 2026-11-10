import 'package:flutter/material.dart';

import '../theme/community_tokens.dart';

/// The blue unread dot (specs.md: 11×11, #0088FF).
class UnreadDot extends StatelessWidget {
  const UnreadDot({super.key, this.semanticsLabel});

  static const size = 11.0;

  /// Read out by screen readers. Null keeps the dot silent, for when the
  /// label is said elsewhere.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      key: const ValueKey('community_unread_dot'),
      width: size,
      height: size,
      decoration: BoxDecoration(color: CommunityColors.of(context).unread, shape: BoxShape.circle),
    );
    final label = semanticsLabel;
    return label == null ? ExcludeSemantics(child: dot) : Semantics(label: label, child: dot);
  }
}

/// [child] with an [UnreadDot] centred on its top-right corner, as on the
/// My History icon (Settings-15) and the 💬 of a card (Settings-17). The
/// dot doesn't change [child]'s size.
class UnreadBadge extends StatelessWidget {
  const UnreadBadge({super.key, required this.child, required this.visible, this.semanticsLabel});

  final Widget child;
  final bool visible;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    if (!visible) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -UnreadDot.size / 2,
          right: -UnreadDot.size / 2,
          child: UnreadDot(semanticsLabel: semanticsLabel),
        ),
      ],
    );
  }
}
