import 'dart:async';

import 'package:flutter/foundation.dart';

/// The one quiet reload after a response whose translations were still on
/// their way. The server sends those texts in the original and keeps
/// translating, so a reload a few seconds later usually has them. Reading
/// never waits for it, and it happens only once per response.
class TranslationRetry {
  /// How long after the response the reload goes out.
  static const delay = Duration(seconds: 3);

  final _timers = <Timer>{};

  /// Runs [reload] once after [delay]. Failures are only logged: the
  /// original is already on screen.
  void schedule(Future<void> Function() reload) {
    late final Timer timer;
    timer = Timer(delay, () async {
      _timers.remove(timer);
      try {
        await reload();
      } catch (e) {
        debugPrint('community: reload for translations failed: $e');
      }
    });
    _timers.add(timer);
  }

  /// Drops every reload not sent yet, for example on dispose.
  void cancelAll() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }
}
