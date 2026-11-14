import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'config/community_config.dart';
import 'core/di/community_dependencies.dart';
import 'core/l10n/label_overrides.dart';
import 'core/navigation/community_navigator.dart';

/// Entry point for host apps.
abstract final class CommunityPackage {
  static CommunityConfig? _config;
  static AppLifecycleListener? _lifecycle;

  /// Sets up the package. Call once at startup, before opening any screen.
  /// Does no network work and doesn't wait for the phone's storage, so it
  /// doesn't slow down app start.
  static Future<void> init(CommunityConfig config) async {
    _config = config;
    LabelOverrides.current = config.labelOverrides;
    CommunityDependencies.register(config);
    // Starts reading the anonymous ID now; requests wait for it, and a
    // failed read is retried on the next request.
    unawaited(CommunityDependencies.identityRepository.requestAnonId());
    // The unread dot: the saved answer at once, then the server's, and
    // again each time the app comes back to the foreground.
    unawaited(CommunityDependencies.meRepository.refresh());
    _lifecycle?.dispose();
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(refreshUnread()));
  }

  /// True while any of the user's own feedback has news: comments from
  /// someone else or a new status since they last opened it. For the dot on
  /// the host's settings icon. Refreshes at [init], when the app comes back
  /// to the foreground and when the community screens close. False before
  /// [init]; the same object across [init] calls, so hosts can keep it.
  static ValueListenable<bool> get hasUnread => CommunityDependencies.hasUnread;

  /// How many of the user's own feedback have news, for the count on the
  /// host's "Community app" row. Updates with [hasUnread]; 0 before [init].
  static ValueListenable<int> get unreadCount => CommunityDependencies.unreadCount;

  /// Asks the server for [hasUnread] and [unreadCount] now. Never throws.
  static Future<void> refreshUnread() {
    _requireInit();
    return CommunityDependencies.meRepository.refresh();
  }

  static void _requireInit() {
    if (_config == null) {
      throw StateError('Call CommunityPackage.init before using the package.');
    }
  }

  /// The config passed to [init].
  ///
  /// Throws a [StateError] when [init] has not been called yet.
  static CommunityConfig get config {
    final config = _config;
    if (config == null) {
      throw StateError('Call CommunityPackage.init before using the package.');
    }
    return config;
  }

  /// Opens the Community App screen full screen, from the host's Settings.
  static Future<void> openCommunity(BuildContext context) {
    if (_config == null) {
      throw StateError('Call CommunityPackage.init before opening the community screens.');
    }
    return CommunityNavigator.open(context, initialRoute: CommunityRoutes.home);
  }

  /// Opens New Feedback full screen, from the host's Settings ("Give
  /// feedback"). After posting, the user lands on All Feedback.
  static Future<void> openNewFeedback(BuildContext context) {
    if (_config == null) {
      throw StateError('Call CommunityPackage.init before opening the community screens.');
    }
    return CommunityNavigator.open(context, initialRoute: CommunityRoutes.newFeedback);
  }

  @visibleForTesting
  static void reset() {
    _config = null;
    LabelOverrides.current = null;
    _lifecycle?.dispose();
    _lifecycle = null;
    CommunityDependencies.unregister();
  }
}
