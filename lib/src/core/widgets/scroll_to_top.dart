import 'package:flutter/material.dart';

import '../l10n/community_localizations.dart';
import '../theme/refresh_style.dart';

/// A long list with a round ↑ button at the bottom right. The button shows
/// when the user, once well down the list, scrolls back up a little; it
/// hides at the top and when they scroll down again, so it never sits on
/// the cards while they read on. Tapping it scrolls smoothly to the top.
///
/// Listens to the scroll notifications of the first vertical list in
/// [child], so the list needs no controller. When another list takes its
/// place (another tab, a reload), the button starts hidden there.
class ScrollToTop extends StatefulWidget {
  const ScrollToTop({super.key, required this.child});

  final Widget child;

  /// Not tuned yet: how far down the list must be, in screen heights,
  /// how far the user scrolls up before it shows, and how far down before
  /// it hides again.
  static const minScreens = 1.0;
  static const showAfterUp = 24.0;
  static const hideAfterDown = 24.0;

  /// Flutter's own scroll to the top, the iOS status bar tap
  /// (material/scaffold.dart, _handleStatusBarTap).
  static const duration = Duration(milliseconds: 1000);
  static const curve = Curves.easeOutCirc;

  /// The button, 16 from the right and the bottom (above the home
  /// indicator).
  static const size = RefreshTokens.minTarget;
  static const margin = RefreshTokens.screenPadding;

  @override
  State<ScrollToTop> createState() => _ScrollToTopState();
}

class _ScrollToTopState extends State<ScrollToTop> {
  ScrollPosition? _position;
  double? _last;
  double _up = 0;
  double _down = 0;
  bool _visible = false;

  void _setVisible(bool visible) {
    if (visible != _visible) setState(() => _visible = visible);
  }

  /// The list under the button, from its own notifications, so a list
  /// that replaced it (a reload, a new filter) starts with it hidden.
  bool _follow(BuildContext? context, ScrollMetrics metrics) {
    final position = context == null ? null : Scrollable.maybeOf(context)?.position;
    if (position == _position) return false;
    _position = position;
    _last = metrics.pixels;
    _up = _down = 0;
    _setVisible(false);
    return true;
  }

  bool _onMetrics(ScrollMetricsNotification notification) {
    final metrics = notification.metrics;
    if (notification.depth != 0 || metrics.axis != Axis.vertical) return false;
    if (!_follow(notification.context, metrics) && metrics.pixels <= 0) {
      _last = metrics.pixels;
      _setVisible(false);
    }
    return false;
  }

  bool _onScroll(ScrollUpdateNotification notification) {
    final metrics = notification.metrics;
    // Only the list itself, not a text field or a row of chips inside it.
    if (notification.depth != 0 || metrics.axis != Axis.vertical) return false;
    if (_follow(notification.context, metrics)) return false;
    final pixels = metrics.pixels;
    final delta = pixels - (_last ?? pixels);
    _last = pixels;
    if (pixels <= 0) {
      _up = _down = 0;
      _setVisible(false);
    } else if (delta < 0) {
      _up -= delta;
      _down = 0;
      if (_up >= ScrollToTop.showAfterUp && pixels >= metrics.viewportDimension * ScrollToTop.minScreens) {
        _setVisible(true);
      }
    } else if (delta > 0) {
      _down += delta;
      _up = 0;
      if (_down >= ScrollToTop.hideAfterDown) _setVisible(false);
    }
    return false;
  }

  void _toTop() {
    final position = _position;
    // The list may have been replaced (a reload) since it was scrolled.
    if (position == null || position.context.notificationContext?.mounted != true) {
      _setVisible(false);
      return;
    }
    position.animateTo(0, duration: ScrollToTop.duration, curve: ScrollToTop.curve);
  }

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // The home indicator, or nothing while the keyboard is up.
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Stack(
      fit: StackFit.expand,
      children: [
        NotificationListener<ScrollMetricsNotification>(
          onNotification: _onMetrics,
          child: NotificationListener<ScrollUpdateNotification>(onNotification: _onScroll, child: widget.child),
        ),
        PositionedDirectional(
          end: ScrollToTop.margin,
          bottom: ScrollToTop.margin + bottom,
          child: IgnorePointer(
            ignoring: !_visible,
            child: ExcludeSemantics(
              excluding: !_visible,
              child: AnimatedScale(
                scale: _visible ? 1 : 0.6,
                duration: _fade,
                curve: Curves.easeOut,
                child: AnimatedOpacity(
                  opacity: _visible ? 1 : 0,
                  duration: _fade,
                  child: Tooltip(
                    message: l.backToTop,
                    child: Material(
                      color: scheme.primary,
                      shape: const CircleBorder(),
                      elevation: _elevation,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _toTop,
                        child: SizedBox.square(
                          dimension: ScrollToTop.size,
                          child: Icon(Icons.arrow_upward_rounded, size: RefreshTokens.iconSize, color: scheme.onPrimary),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  static const _fade = Duration(milliseconds: 150);

  /// Lifts it off the cards it floats over.
  static const _elevation = 4.0;
}
