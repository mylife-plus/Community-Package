import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/community_tokens.dart';
import '../theme/refresh_style.dart';
import 'refresh_buttons.dart';

// The only file that opens raw sheets, dialogs and snackbars. Everything uses
// Flutter's own APIs with the package's context, so host apps need no
// GetMaterialApp.

/// A bottom sheet in the package's style: surfaceContainerHigh, 24 at the
/// top and a drag handle. It grows with its content up to the whole screen
/// below the status bar, so long content must scroll; a Column with an
/// Expanded child fills that height. Dragging the sheet down closes it with
/// null. [barrierColor] dims the screen behind it; null keeps Flutter's
/// default.
///
/// The result normally arrives as soon as the sheet starts closing. With
/// [untilGone] it arrives once the sheet has slid away, for a result that
/// opens another popup: otherwise the next one slides in while this one is
/// still on screen, a popup on a popup. [TransitionRoute.completed] is the
/// end of that animation (flutter/lib/src/widgets/routes.dart, "This future
/// completes once the animation has been dismissed").
///
/// [id] names the sheet: while one with the same id is open or still
/// sliding away, another is not opened and the call gives null at once
/// (see [_claimPopup]).
Future<T?> showCommunitySheet<T>(
  BuildContext context, {
  required Object id,
  required WidgetBuilder builder,
  Color? barrierColor,
  bool untilGone = false,
}) {
  // showModalBottomSheet's route, built here so its end can be awaited
  // (material/bottom_sheet.dart, showModalBottomSheet).
  final navigator = Navigator.of(context);
  if (!_claimPopup(navigator, id)) return Future<T?>.value();
  final localizations = MaterialLocalizations.of(context);
  final route = ModalBottomSheetRoute<T>(
    capturedThemes: InheritedTheme.capture(from: context, to: navigator.context),
    barrierLabel: localizations.scrimLabel,
    barrierOnTapHint: localizations.scrimOnTapHint(localizations.bottomSheetLabel),
    modalBarrierColor: barrierColor ?? Theme.of(context).bottomSheetTheme.modalBarrierColor,
    // Without this Flutter caps the sheet at 9/16 of the screen height.
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: RefreshColors.sheet(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(RefreshTokens.sheetRadius)),
    ),
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Drawn here rather than with showDragHandle, so its colour
        // doesn't depend on the host's onSurfaceVariant.
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Center(
            child: Container(
              width: 32,
              height: 4,
              decoration: ShapeDecoration(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.28),
                shape: const StadiumBorder(),
              ),
            ),
          ),
        ),
        Flexible(child: builder(context)),
      ],
    ),
  );
  final popped = navigator.push(route);
  _releaseWhenGone(navigator, id, route);
  return untilGone ? route.completed : popped;
}

/// The ids of the popups open in each Navigator, from opening until they
/// are gone from the screen.
final _openPopups = Expando<Set<Object>>('community popups');

/// Whether the popup [id] may open: false while one with that id is open
/// or still closing. A popup lets taps through to the screen below while
/// it slides or fades away (flutter/lib/src/widgets/routes.dart: the
/// barrier ignores taps unless its animation runs forward, and the
/// popup's content ignores them while it runs in reverse), so without
/// this a tap at that moment could open the same popup again, under the
/// one that comes next.
bool _claimPopup(NavigatorState navigator, Object id) => (_openPopups[navigator] ??= <Object>{}).add(id);

/// Frees [id] once [route] is gone: [TransitionRoute.completed] completes
/// when the route is disposed, after its closing animation.
void _releaseWhenGone(NavigatorState navigator, Object id, TransitionRoute<Object?> route) {
  unawaited(route.completed.whenComplete(() => _openPopups[navigator]?.remove(id)));
}

/// Whether the popup [id] is open or still closing in [context]'s
/// Navigator. For tests.
@visibleForTesting
bool isCommunityPopupOpen(BuildContext context, Object id) =>
    _openPopups[Navigator.of(context)]?.contains(id) ?? false;

/// A small menu that drops down from the widget [anchorContext] belongs to,
/// like Flutter's PopupMenuButton: same overlay coordinates
/// (material/popup_menu.dart, PopupMenuButtonState.showButtonMenu), a
/// transparent barrier, and back or a tap outside closes it with null.
/// [builder]'s content keeps its own size, up to the screen. One menu at a
/// time: while one is open or fading away, another gives null at once.
Future<T?> showCommunityDropdown<T>(BuildContext anchorContext, {required WidgetBuilder builder}) {
  final navigator = Navigator.of(anchorContext);
  if (!_claimPopup(navigator, _dropdownId)) return Future<T?>.value();
  final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
  final button = anchorContext.findRenderObject()! as RenderBox;
  final anchor = Rect.fromPoints(
    button.localToGlobal(Offset.zero, ancestor: overlay),
    button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
  );
  final route = _DropdownRoute<T>(
    anchor: anchor,
    builder: builder,
    barrierLabel: MaterialLocalizations.of(anchorContext).modalBarrierDismissLabel,
  );
  final popped = navigator.push(route);
  _releaseWhenGone(navigator, _dropdownId, route);
  return popped;
}

const _dropdownId = 'community dropdown';

class _DropdownRoute<T> extends PopupRoute<T> {
  _DropdownRoute({required this.anchor, required this.builder, required this.barrierLabel});

  final Rect anchor;
  final WidgetBuilder builder;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 150);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final padding = MediaQuery.paddingOf(context);
    return CustomSingleChildLayout(
      delegate: _DropdownLayout(anchor: anchor, padding: padding),
      child: Builder(builder: builder),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut), child: child);
}

/// Places the menu just below its anchor, left edges lined up, and keeps it
/// on screen.
class _DropdownLayout extends SingleChildLayoutDelegate {
  _DropdownLayout({required this.anchor, required this.padding});

  /// Gap between the anchor and the menu, and to the screen edges.
  static const _gap = 4.0;
  static const _screenMargin = CommunityTokens.screenPadding;

  final Rect anchor;
  final EdgeInsets padding;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final space = constraints.biggest;
    final below = space.height - anchor.bottom - _gap - padding.bottom - _screenMargin;
    final above = anchor.top - _gap - padding.top - _screenMargin;
    return BoxConstraints(
      maxWidth: space.width - _screenMargin * 2,
      maxHeight: math.max(math.max(below, above), 0),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxX = size.width - _screenMargin - childSize.width;
    final x = anchor.left.clamp(_screenMargin, math.max(maxX, _screenMargin)).toDouble();
    final fitsBelow = anchor.bottom + _gap + childSize.height <= size.height - padding.bottom - _screenMargin;
    final y = fitsBelow ? anchor.bottom + _gap : anchor.top - _gap - childSize.height;
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_DropdownLayout oldDelegate) =>
      anchor != oldDelegate.anchor || padding != oldDelegate.padding;
}

/// Closes the sheet or dialog [context] is in, with [result].
void closePopup<T>(BuildContext context, [T? result]) => Navigator.of(context).pop(result);

/// A short message at the bottom of the screen: floating, radius 12, 16
/// from the sides. [bottomClearance] lifts it above buttons at the bottom
/// of a screen's body: the Scaffold only clears its own bottom bar and
/// floating action button.
void showCommunitySnackBar(BuildContext context, String message, {double bottomClearance = 0}) {
  // Material's snackbar colours: the inverse surface stands out from the
  // screen behind it (https://m3.material.io/components/snackbar/specs).
  // Set here because a host theme may pick a background close to its cards
  // (Inventory's dark snackbar was hard to notice on the list).
  final colors = Theme.of(context).colorScheme;
  final content = Text(
    message,
    style: RefreshTokens.body(context, color: colors.onInverseSurface, weight: FontWeight.w500)?.copyWith(height: 1.3),
  );
  final snackBar = SnackBar(
    content: content,
    backgroundColor: colors.inverseSurface,
    behavior: SnackBarBehavior.floating,
    elevation: 2,
    padding: const EdgeInsets.symmetric(horizontal: RefreshTokens.screenPadding, vertical: 14),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(RefreshTokens.controlRadius)),
    margin: EdgeInsets.fromLTRB(
      RefreshTokens.screenPadding,
      0,
      RefreshTokens.screenPadding,
      _snackBarBottom + bottomClearance,
    ),
  );
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(snackBar);
}

/// A floating snackbar's gap to whatever is below it.
const _snackBarBottom = 12.0;

/// A popup (like [showCommunityConfirm]) with
/// [builder]'s content: the sheet colour, radius 24. Tapping outside or
/// back closes it with null. [horizontalInset] is the gap to the screen's
/// sides; [backgroundColor] defaults to the sheet colour. [id] works as
/// in [showCommunitySheet]: no second copy while one is open or closing.
Future<T?> showCommunityDialog<T>(
  BuildContext context, {
  required Object id,
  required WidgetBuilder builder,
  double horizontalInset = RefreshTokens.screenPadding,
  Color? backgroundColor,
}) {
  // showDialog's route, built here so its end can be awaited
  // (material/dialog.dart, showDialog).
  final navigator = Navigator.of(context);
  if (!_claimPopup(navigator, id)) return Future<T?>.value();
  final route = DialogRoute<T>(
    context: context,
    themes: InheritedTheme.capture(from: context, to: navigator.context),
    barrierColor: DialogTheme.of(context).barrierColor ?? Theme.of(context).dialogTheme.barrierColor ?? Colors.black54,
    builder: (dialogContext) => Dialog(
      backgroundColor: backgroundColor ?? RefreshColors.sheet(dialogContext),
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: horizontalInset, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(RefreshTokens.sheetRadius)),
      child: Builder(builder: builder),
    ),
  );
  final popped = navigator.push(route);
  _releaseWhenGone(navigator, id, route);
  return popped;
}

/// Asks [title] with a [cancelLabel] (outlined, left) and a red
/// [confirmLabel] (right), as on Edit comment. True only when the user
/// confirms; tapping outside or back counts as cancel. [highlight], a part
/// of [title] such as an ID, is set apart inside the sentence. One
/// question at a time: a second gives false at once.
Future<bool> showCommunityConfirm(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required String cancelLabel,
  String? highlight,
}) async {
  final confirmed = await showCommunityDialog<bool>(
    context,
    id: _confirmId,
    builder: (dialogContext) => Padding(
      padding: const EdgeInsets.all(RefreshTokens.sheetPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Scrolls when a long question (the Unlink popup in German on
          // a small phone) is taller than the screen allows.
          Flexible(
            child: SingleChildScrollView(
              child: Text.rich(
                _highlighted(dialogContext, title, highlight),
                textAlign: TextAlign.center,
                style: RefreshTokens.title(dialogContext)?.copyWith(height: RefreshTokens.bodyLineHeight),
              ),
            ),
          ),
          const SizedBox(height: RefreshTokens.sheetPadding),
          RefreshButtonPair(
            start: RefreshButton(
              label: cancelLabel,
              kind: RefreshButtonKind.secondary,
              onPressed: () => closePopup(dialogContext, false),
            ),
            end: RefreshButton(
              label: confirmLabel,
              kind: RefreshButtonKind.destructive,
              onPressed: () => closePopup(dialogContext, true),
            ),
          ),
        ],
      ),
    ),
  );
  return confirmed ?? false;
}

const _confirmId = 'community confirm';

/// [text] with [part] in a monospaced face, SemiBold, in the primary colour
/// at 4.5:1 on the popup. A break may follow each hyphen, so a long ID
/// wraps between its groups rather than inside one.
TextSpan _highlighted(BuildContext context, String text, String? part) {
  final at = part == null || part.isEmpty ? -1 : text.indexOf(part);
  if (at < 0) return TextSpan(text: text);
  final scheme = Theme.of(context).colorScheme;
  return TextSpan(
    children: [
      TextSpan(text: text.substring(0, at)),
      TextSpan(
        text: part!.replaceAll('-', '-\u200B'),
        style: TextStyle(
          fontFamily: 'monospace',
          fontFamilyFallback: const ['Menlo', 'Courier New'],
          fontWeight: FontWeight.w600,
          color: RefreshColors.readable(scheme.primary, scheme.onSurface, RefreshColors.sheet(context), 4.5),
        ),
      ),
      TextSpan(text: text.substring(at + part.length)),
    ],
  );
}

/// Runs [action] behind a blocking loading dialog, the pattern for actions
/// such as submit. The dialog closes however [action] ends; its result or
/// error is passed on.
Future<T> runWithLoading<T>(BuildContext context, Future<T> Function() action) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator()),
    ),
  );
  unawaited(navigator.push(route));
  try {
    return await action();
  } finally {
    if (route.isCurrent) {
      navigator.pop();
    } else if (route.isActive) {
      navigator.removeRoute(route);
    }
  }
}
