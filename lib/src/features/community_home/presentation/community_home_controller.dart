import 'dart:async';

import 'package:get/get.dart';

import '../../../data/repositories/me_repository.dart';

/// State of the Community App screen: how many of the user's own feedback
/// have news, for the count on "all Feedback" (Hashtag Groups).
class CommunityHomeController extends GetxController {
  CommunityHomeController(this._me);

  final MeRepository _me;
  StreamSubscription<Set<int>>? _subscription;
  bool _closed = false;

  int unreadCount = 0;

  @override
  void onInit() {
    super.onInit();
    unreadCount = _me.numbers.length;
    _subscription = _me.unreadStream.listen(_onUnread);
    unawaited(_me.refresh());
  }

  @override
  void onClose() {
    _closed = true;
    _subscription?.cancel();
    super.onClose();
  }

  void _onUnread(Set<int> numbers) {
    if (_closed) return;
    unreadCount = numbers.length;
    update();
  }
}
