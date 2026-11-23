import 'package:flutter/material.dart';

import '../theme/refresh_style.dart';

/// Placeholder with the shape of a [FeedbackCard], shown while a list loads.
class FeedbackCardSkeleton extends StatefulWidget {
  const FeedbackCardSkeleton({super.key});

  @override
  State<FeedbackCardSkeleton> createState() => _FeedbackCardSkeletonState();
}

class _FeedbackCardSkeletonState extends State<FeedbackCardSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.06,
    upperBound: 0.14,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  /// The card's shape: card colour, radius 16, a faint edge, 16 inside,
  /// the 48 high top row, two lines of text and the bottom row with the
  /// heart pill.
  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: RefreshColors.card(context),
          border: Border.all(color: RefreshColors.faintBorder(context)),
          borderRadius: BorderRadius.circular(RefreshTokens.cardRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(RefreshTokens.cardPadding, 0, RefreshTokens.cardPadding, 12),
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (context, _) {
              final bar = onSurface.withValues(alpha: _pulse.value);
              const radius = _barRadius;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: RefreshTokens.minTarget,
                    child: Row(
                      children: [
                        _Bar(color: bar, width: 56, height: 16, radius: radius),
                        const Spacer(),
                        _Bar(color: bar, width: 40, height: 12, radius: radius),
                      ],
                    ),
                  ),
                  _Bar(color: bar, height: 14, radius: radius),
                  const SizedBox(height: 8),
                  _Bar(color: bar, width: 200, height: 14, radius: radius),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _Bar(color: bar, width: 90, height: 16, radius: radius),
                      const Spacer(),
                      _Bar(color: bar, width: 40, height: 16, radius: radius),
                      const SizedBox(width: 8),
                      _Bar(color: bar, width: 64, height: 40, radius: 20),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  static const _barRadius = 6.0;
}

class _Bar extends StatelessWidget {
  const _Bar({required this.color, required this.height, required this.radius, this.width});

  final Color color;
  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width ?? double.infinity,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}
