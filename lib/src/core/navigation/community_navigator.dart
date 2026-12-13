import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/community_home/presentation/community_home_screen.dart';
import '../../features/costs_tips/presentation/costs_tips_screen.dart';
import '../../features/feedback_detail/presentation/feedback_detail_screen.dart';
import '../../features/feedback_list/presentation/feedback_list_screen.dart';
import '../../data/models/feedback_query.dart';
import '../../features/new_feedback/presentation/new_feedback_screen.dart';
import '../di/community_dependencies.dart';
import '../l10n/community_localizations.dart';
import '../theme/community_theme.dart';
import '../widgets/community_popups.dart';
import '../widgets/notice_popup.dart';
import 'community_screens.dart';

/// Route names inside the package's own Navigator.
abstract final class CommunityRoutes {
  static const home = '/community';
  static const feedbackList = '/feedback';
  static const newFeedback = '/feedback/new';
  static const myHistory = '/feedback/mine';
  static const progress = '/feedback/progress';
  static const costsTips = '/costs-tips';

  /// Takes the feedback's number as the route's arguments, or a record
  /// `(number:, commentId:)` to show one of its comments.
  static const feedbackDetail = '/feedback/detail';
}

/// The package's nested Navigator. Host apps never see these routes; they
/// open the flow with [CommunityNavigator.open]. Each opening shows the
/// admin's notices this user hasn't seen yet.
class CommunityNavigator extends StatefulWidget {
  const CommunityNavigator({super.key, required this.initialRoute});

  final String initialRoute;

  /// Opens the community flow full screen, above the host's bottom bars.
  /// Like every package screen, it slides in from the right and back out to
  /// the right, on iOS and Android alike. When it closes, the unread state is asked again, so the host's dots
  /// match what the user just read.
  static Future<void> open(BuildContext context, {required String initialRoute}) {
    return Navigator.of(context, rootNavigator: true)
        .push(CupertinoPageRoute<void>(builder: (_) => CommunityNavigator(initialRoute: initialRoute)))
        .whenComplete(() => unawaited(CommunityDependencies.meRepository.refresh()));
  }

  /// All Feedback, on top of the current package screen.
  static Future<void> openFeedbackList(BuildContext context) =>
      Navigator.of(context).pushNamed(CommunityRoutes.feedbackList);

  /// My History, on top of the current package screen.
  static Future<void> openMyHistory(BuildContext context) =>
      Navigator.of(context).pushNamed(CommunityRoutes.myHistory);

  /// Follow the Progress, on top of the current package screen.
  static Future<void> openProgress(BuildContext context) =>
      Navigator.of(context).pushNamed(CommunityRoutes.progress);

  /// Costs & Tips, on top of the current package screen.
  static Future<void> openCostsTips(BuildContext context) =>
      Navigator.of(context).pushNamed(CommunityRoutes.costsTips);

  /// New Feedback, on top of the current package screen. With
  /// [thenAllFeedback] the post lands on All Feedback instead of the screen
  /// it came from: Follow the Progress would not show a post without a
  /// status.
  static Future<void> openNewFeedback(BuildContext context, {bool thenAllFeedback = false}) =>
      Navigator.of(context).pushNamed(
        CommunityRoutes.newFeedback,
        arguments: thenAllFeedback ? const _ThenAllFeedback() : null,
      );

  /// The detail of feedback [number], on top of the current package screen.
  /// Only the number travels; the screen loads the rest. With [commentId]
  /// (from My History) the screen scrolls that comment or reply into view.
  static Future<void> openFeedbackDetail(BuildContext context, int number, {int? commentId}) =>
      Navigator.of(context).pushNamed(
        CommunityRoutes.feedbackDetail,
        arguments: commentId == null ? number : (number: number, commentId: commentId),
      );

  /// After a post from New Feedback: back to the list it was opened from,
  /// or, when the flow started on New Feedback or came from Follow the
  /// Progress, All Feedback in its place.
  static void showFeedbackListAfterPost(BuildContext context) {
    final inner = Navigator.of(context);
    final thenAllFeedback = ModalRoute.of(context)?.settings.arguments is _ThenAllFeedback;
    if (inner.canPop() && !thenAllFeedback) {
      inner.pop();
    } else {
      inner.pushReplacementNamed(CommunityRoutes.feedbackList);
    }
  }

  /// Opens [url] in the browser or the app that handles it. Tells the user
  /// when nothing could open it.
  static Future<void> openExternalUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    var opened = false;
    if (uri != null) {
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } on Exception catch (e) {
        debugPrint('community: could not open $url: $e');
      }
    }
    if (!opened && context.mounted) {
      showCommunitySnackBar(context, CommunityLocalizations.of(context).linkFailed);
    }
  }

  /// Back from a package screen: pops inside the package, or closes the
  /// whole flow from its first screen.
  static void back(BuildContext context) {
    final inner = Navigator.of(context);
    if (inner.canPop()) {
      inner.pop();
    } else {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  @override
  State<CommunityNavigator> createState() => _CommunityNavigatorState();
}

class _CommunityNavigatorState extends State<CommunityNavigator> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    unawaited(_showNotices());
  }

  /// The admin's unseen notices to this user, over the first screen. Every
  /// opening asks again, so a notice not seen yet (or not marked seen
  /// because the phone was offline) comes back.
  Future<void> _showNotices() async {
    final me = CommunityDependencies.meRepository;
    final notices = await me.unseenNotices();
    // The navigator's own context: under the package theme, so the popups
    // look like the rest of the package.
    final context = _navigatorKey.currentContext;
    if (notices.isEmpty || !mounted || context == null || !context.mounted) return;
    await showNotices(context, notices, markSeen: me.markNoticeSeen);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Content is requested in the reader's app language, even where the
    // package has no labels for it yet.
    CommunityDependencies.api.languageCode = Localizations.localeOf(context).languageCode;
  }

  @override
  Widget build(BuildContext context) {
    // System back pops the inner Navigator first; from its first route the
    // outer route (this whole flow) pops as usual.
    return Theme(
      data: communityTheme(Theme.of(context)),
      child: CommunityScreens(
        screens: CommunityDependencies.config.screens,
        child: NavigatorPopHandler<Object?>(
          onPopWithResult: (_) => _navigatorKey.currentState?.maybePop(),
          child: Navigator(
            key: _navigatorKey,
            initialRoute: widget.initialRoute,
            // One route per flow start. The default splits '/feedback' into
            // '/' and '/feedback' and pushes both.
            onGenerateInitialRoutes: (_, name) => [_route(RouteSettings(name: name))],
            onGenerateRoute: _route,
          ),
        ),
      ),
    );
  }

  /// Every screen slides in from the right and back out to the right
  /// ([CupertinoPageRoute]), on Android too, where the host's theme would
  /// otherwise fade or zoom.
  static Route<void> _route(RouteSettings settings) {
    switch (settings.name) {
      case CommunityRoutes.feedbackList:
        return CupertinoPageRoute<void>(
          settings: settings,
          builder: (_) => const FeedbackListScreen(),
        );
      case CommunityRoutes.myHistory:
        return CupertinoPageRoute<void>(
          settings: settings,
          builder: (_) => const FeedbackListScreen(scope: FeedbackScope.mine),
        );
      case CommunityRoutes.progress:
        return CupertinoPageRoute<void>(
          settings: settings,
          builder: (_) => const FeedbackListScreen(scope: FeedbackScope.progress),
        );
      case CommunityRoutes.costsTips:
        return CupertinoPageRoute<void>(
          settings: settings,
          builder: (_) => const CostsTipsScreen(),
        );
      case CommunityRoutes.newFeedback:
        return CupertinoPageRoute<void>(
          settings: settings,
          builder: (_) => const NewFeedbackScreen(),
        );
      case CommunityRoutes.feedbackDetail:
        final arguments = settings.arguments;
        final (number, commentId) = switch (arguments) {
          final int number => (number, null),
          (number: final int number, commentId: final int commentId) => (number, commentId),
          _ => (null, null),
        };
        if (number != null) {
          return CupertinoPageRoute<void>(
            settings: settings,
            builder: (_) => FeedbackDetailScreen(number: number, focusCommentId: commentId),
          );
        }
        // Opened without a number: All Feedback instead of a broken screen.
        return CupertinoPageRoute<void>(
          settings: settings,
          builder: (_) => const FeedbackListScreen(),
        );
      case CommunityRoutes.home:
      default:
        return CupertinoPageRoute<void>(
          settings: settings,
          builder: (_) => const CommunityHomeScreen(),
        );
    }
  }
}

/// The New Feedback route's argument from Follow the Progress.
class _ThenAllFeedback {
  const _ThenAllFeedback();
}
