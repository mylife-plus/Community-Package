import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/state/loading_state.dart';
import '../../../data/models/costs_tips.dart';
import '../../../data/models/feedback_item.dart';
import '../../../data/repositories/costs_tips_repository.dart';
import '../../../data/repositories/feedback_repository.dart';

/// The two tabs of Costs & Tips.
enum CostsTipsTab { costs, tips }

/// Tips of one month, newest first, in the phone's time zone.
class TipMonth {
  const TipMonth({required this.year, required this.month, required this.totalCents, required this.tips});

  final int year;

  /// 1 for January.
  final int month;
  final int totalCents;
  final List<Tip> tips;
}

/// Tips of one year, newest month first.
class TipYear {
  const TipYear({required this.year, required this.totalCents, required this.months});

  final int year;
  final int totalCents;
  final List<TipMonth> months;
}

/// State of Costs & Tips (Settings-19, -21): both tabs load when the screen
/// opens, so switching is instant. Data arrives through the repository
/// streams.
class CostsTipsController extends GetxController {
  CostsTipsController(this._repository, this._feedback);

  final CostsTipsRepository _repository;
  final FeedbackRepository _feedback;

  StreamSubscription<CostsSummary>? _costsSubscription;
  StreamSubscription<TipsSummary>? _tipsSubscription;
  StreamSubscription<bool>? _reachableSubscription;
  AppLifecycleListener? _lifecycle;
  bool _closed = false;

  /// The 🧧 button opened the Payment Link; when the app comes back, the
  /// tips are checked again so a fresh tip shows.
  bool _awaitingTip = false;

  CostsTipsTab tab = CostsTipsTab.costs;

  LoadingState costsState = LoadingState.idle;
  CostsSummary? costs;
  AppError? costsError;

  LoadingState tipsState = LoadingState.idle;
  TipsSummary? tips;
  AppError? tipsError;

  /// [tips] by year and month.
  List<TipYear> tipYears = const [];

  /// Collapsed years (`2026`) and months (`2026-12`).
  final Set<String> _collapsed = {};

  /// The backend could not be reached.
  bool offline = false;

  /// Saved data is on screen while offline.
  bool get showOfflineBar => offline && (tab == CostsTipsTab.costs ? costs != null : tips != null);

  @override
  void onInit() {
    super.onInit();
    _costsSubscription = _repository.costsStream.listen(_onCosts);
    _tipsSubscription = _repository.tipsStream.listen(_onTips);
    _reachableSubscription = _repository.reachableStream.listen(_onReachable);
    offline = !_repository.reachable;
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    loadCosts();
    loadTips();
  }

  @override
  void onClose() {
    _closed = true;
    _costsSubscription?.cancel();
    _tipsSubscription?.cancel();
    _reachableSubscription?.cancel();
    _lifecycle?.dispose();
    super.onClose();
  }

  void selectTab(CostsTipsTab next) {
    if (next == tab) return;
    tab = next;
    update();
  }

  /// First load, and the retry after an error.
  Future<void> loadCosts() async {
    if (costs == null) {
      costsState = LoadingState.loading;
      costsError = null;
      update();
    }
    try {
      await _repository.getCosts();
    } on AppError catch (e) {
      if (_closed || costs != null) return;
      costsError = e;
      costsState = LoadingState.error;
      update();
    }
  }

  /// First load, and the retry after an error.
  Future<void> loadTips() async {
    if (tips == null) {
      tipsState = LoadingState.loading;
      tipsError = null;
      update();
    }
    try {
      await _repository.getTips();
    } on AppError catch (e) {
      if (_closed || tips != null) return;
      tipsError = e;
      tipsState = LoadingState.error;
      update();
    }
  }

  /// Pull-to-refresh of the tab on screen. On the Tips tab the backend
  /// reads Stripe now, at most once a minute. Returns the error to tell the
  /// user about, and on the Tips tab what the backend did; what is on
  /// screen stays.
  Future<({AppError? error, TipsRefresh? tips})> refreshTab() async {
    try {
      if (tab == CostsTipsTab.costs) {
        await _repository.getCosts(forceRefresh: true);
        return (error: null, tips: null);
      }
      final fresh = await _repository.getTips(forceRefresh: true);
      return (error: null, tips: fresh.refresh);
    } on AppError catch (e) {
      return (error: e, tips: null);
    }
  }

  /// The 🧧 button is about to open the Payment Link.
  void onTipLinkOpened() => _awaitingTip = true;

  /// Back from the Payment Link: shows the Tips tab and checks for the new
  /// tip. Quiet: a failure leaves the tips as they are.
  void _onResume() {
    if (_closed || !_awaitingTip) return;
    _awaitingTip = false;
    selectTab(CostsTipsTab.tips);
    unawaited(
      _repository.getTips(forceRefresh: true).then<void>((_) {}, onError: (Object e) {
        debugPrint('community: tips check after the Payment Link failed: $e');
      }),
    );
  }

  /// Hearts a feedback on the Costs tab, or takes the heart back. Returns
  /// the error to tell the user about, if any.
  Future<AppError?> toggleReaction(FeedbackItem item) async {
    try {
      await _feedback.setReaction(item, on: !item.reacted);
      return null;
    } on AppError catch (e) {
      return e;
    }
  }

  bool isYearCollapsed(int year) => _collapsed.contains('$year');

  bool isMonthCollapsed(int year, int month) => _collapsed.contains('$year-$month');

  void toggleYear(int year) => _toggle('$year');

  void toggleMonth(int year, int month) => _toggle('$year-$month');

  void _toggle(String key) {
    if (!_collapsed.remove(key)) _collapsed.add(key);
    update();
  }

  void _onCosts(CostsSummary next) {
    if (_closed) return;
    costs = next;
    costsError = null;
    costsState = next.items.isEmpty ? LoadingState.empty : LoadingState.success;
    update();
  }

  void _onTips(TipsSummary next) {
    if (_closed) return;
    tips = next;
    tipYears = groupTips(next.items);
    tipsError = null;
    tipsState = next.items.isEmpty ? LoadingState.empty : LoadingState.success;
    update();
  }

  void _onReachable(bool reachable) {
    if (_closed) return;
    offline = !reachable;
    update();
  }

  /// [tips] by year and month in the phone's time zone, newest first.
  static List<TipYear> groupTips(List<Tip> tips) {
    final byMonth = <(int, int), List<Tip>>{};
    for (final tip in tips) {
      final local = tip.createdAt.toLocal();
      byMonth.putIfAbsent((local.year, local.month), () => []).add(tip);
    }
    final keys = byMonth.keys.toList()..sort((a, b) => a.$1 != b.$1 ? b.$1 - a.$1 : b.$2 - a.$2);
    final years = <TipYear>[];
    for (final (year, month) in keys) {
      final monthTips = byMonth[(year, month)]!..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final entry = TipMonth(
        year: year,
        month: month,
        totalCents: monthTips.fold(0, (sum, t) => sum + t.amountCents),
        tips: monthTips,
      );
      if (years.isNotEmpty && years.last.year == year) {
        final last = years.removeLast();
        years.add(
          TipYear(year: year, totalCents: last.totalCents + entry.totalCents, months: [...last.months, entry]),
        );
      } else {
        years.add(TipYear(year: year, totalCents: entry.totalCents, months: [entry]));
      }
    }
    return years;
  }
}
