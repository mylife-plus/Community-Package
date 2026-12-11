import 'package:flutter/material.dart';

import '../theme/refresh_style.dart';
import 'emoji_text.dart';

/// One half of a [CommunitySegmentedSwitch].
typedef SwitchSegment<T> = ({T value, String emoji, String label});

/// A two-way switch in the refreshed look (Costs / Tips, Feedback /
/// Comments): a 48 high track in the field colour, radius 12; the selected
/// part has a tonal primary fill. Labels 15 SemiBold, emoji 20.
class CommunitySegmentedSwitch<T> extends StatelessWidget {
  const CommunitySegmentedSwitch({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelected,
  });

  final List<SwitchSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Figma's 252 wide, 48 high for the touch target.
  static const size = Size(252, RefreshTokens.minTarget);
  static const _inset = 4.0;
  static const _emojiSize = 20.0;
  static const _emojiGap = 8.0;

  /// The selected part's fill: primary at 14% over the track.
  static Color selectedFill(BuildContext context) => RefreshColors.tonal(context, on: RefreshColors.field(context));

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size.width,
      height: size.height,
      padding: const EdgeInsets.all(_inset),
      decoration: BoxDecoration(
        color: RefreshColors.field(context),
        borderRadius: BorderRadius.circular(RefreshTokens.controlRadius),
      ),
      child: Row(
        children: [
          for (final segment in segments) Expanded(child: _part(context, segment)),
        ],
      ),
    );
  }

  Widget _part(BuildContext context, SwitchSegment<T> segment) {
    final isSelected = segment.value == selected;
    final track = RefreshColors.field(context);
    final radius = BorderRadius.circular(RefreshTokens.controlRadius - _inset);
    return Semantics(
      selected: isSelected,
      button: true,
      child: Material(
        color: isSelected ? selectedFill(context) : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: () => onSelected(segment.value),
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(
              // Long translations shrink instead of wrapping.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EmojiText(segment.emoji, size: _emojiSize),
                    const SizedBox(width: _emojiGap),
                    Text(
                      segment.label,
                      maxLines: 1,
                      style: RefreshTokens.body(
                        context,
                        weight: FontWeight.w600,
                        color: isSelected ? null : RefreshColors.meta(context, on: track),
                      )?.copyWith(height: 1.2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
