import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/state/loading_state.dart';
import '../../../data/models/costs_tips.dart';
import '../../../data/models/feedback_item.dart';
import '../../../data/repositories/admin_repository.dart';
import '../../../data/repositories/costs_tips_repository.dart';
import '../../../data/repositories/feedback_repository.dart';

/// The two tabs of Costs & Tips.
enum CostsTipsTab { costs, tips }

/// One row of the Costs tab: a feedback with a cost, or a cost the admin
/// added on its own.
sealed class CostEntry {
  const CostEntry();

  /// For the order, newest first, and the month it is listed under.
  DateTime get time;

  /// The amount, for the month's and the year's totals.
  int get cents;
}

class FeedbackCostEntry extends CostEntry {
  const FeedbackCostEntry(this.item);

  final FeedbackItem item;

  /// The backend keeps no date for when the cost was set, so the
  /// feedback's own date.
  @override
  DateTime get time => item.createdAt.toLocal();

  @override
  int get cents => item.costCents ?? 0;
}

class ManualCostEntry extends CostEntry {
  const ManualCostEntry(this.cost);

  final ManualCost cost;

  @override
  DateTime get time => cost.day;

  @override
  int get cents => cost.amountCents;
}

/// What the admin entered in the add Cost sheet.
class NewCost {
  const NewCost({required this.day, required this.categoryId, required this.description, required this.amountCents});

  final DateTime day;
  final int categoryId;
  final String description;
  final int amountCents;
}

/// What the admin entered in the add Tip sheet.
class NewTip {
  const NewTip({required this.day, required this.emoji, required this.title, required this.amountCents});

  final DateTime day;
  /// None is null.
  final String? emoji;
  final String title;
  final int amountCents;
}

/// Tips or costs of one month, newest first, in the phone's time zone.
class MonthGroup<T> {
  const MonthGroup({required this.year, required this.month, required this.totalCents, required this.rows});

  final int year;

  /// 1 for January.
  final int month;
  final int totalCents;
  final List<T> rows;
}

/// Tips or costs of one year, newest month first.
class YearGroup<T> {
  const YearGroup({required this.year, required this.totalCents, required this.months});

  final int year;
  final int totalCents;
  final List<MonthGroup<T>> months;
}

/// State of Costs & Tips (Settings-19, -21): both tabs load when the screen
/// opens, so switching is instant. Data arrives through the repository
/// streams.
class CostsTipsController extends GetxController {
  CostsTipsController(this._repository, this._feedback, this._admin);

  final CostsTipsRepository _repository;
  final FeedbackRepository _feedback;
  final AdminRepository _admin;

  StreamSubscription<CostsSummary>? _costsSubscription;
  StreamSubscription<TipsSummary>? _tipsSubscription;
  StreamSubscription<bool>? _reachableSubscription;
  StreamSubscription<bool>? _adminSubscription;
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

  /// [costs]' feedback and manual costs together, by year and month.
  List<YearGroup<CostEntry>> costYears = const [];

  /// [tips] by year and month.
  List<YearGroup<Tip>> tipYears = const [];

  /// Signed in as admin: the + next to Total, and manual rows can be
  /// deleted.
  bool isAdmin = false;

  /// Collapsed years (`tips:2026`) and months (`tips:2026-12`), each tab
  /// its own.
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
    _adminSubscription = _admin.adminStream.listen(_onAdmin);
    offline = !_repository.reachable;
    isAdmin = _admin.isAdmin;
    // Reads the saved login the first time; a change arrives on the stream.
    unawaited(_admin.load());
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
    _adminSubscription?.cancel();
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
      _repository
          .getTips(forceRefresh: true)
          .then<void>(
            (_) {},
            onError: (Object e) {
              debugPrint('community: tips check after the Payment Link failed: $e');
            },
          ),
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

  /// The categories for the add Cost sheet.
  Future<List<CostCategory>> loadCategories() => _repository.getCategories();

  /// A new category from the add Cost sheet.
  Future<CostCategory> addCategory({required String? emoji, required String name}) =>
      _repository.addCategory(emoji: emoji, name: name);

  /// Saves [cost]. Returns the error to tell the admin about, if any.
  Future<AppError?> addCost(NewCost cost) => _run(
    () => _repository.addCost(
      day: cost.day,
      categoryId: cost.categoryId,
      description: cost.description,
      amountCents: cost.amountCents,
    ),
  );

  /// Saves [tip]. Returns the error to tell the admin about, if any.
  Future<AppError?> addTip(NewTip tip) =>
      _run(() => _repository.addTip(day: tip.day, emoji: tip.emoji, title: tip.title, amountCents: tip.amountCents));

  /// Saves new values for [old]. Returns the error to tell the admin about.
  Future<AppError?> updateCost(ManualCost old, NewCost cost) => _run(
    () => _repository.updateCost(
      old.id,
      day: cost.day,
      categoryId: cost.categoryId,
      description: cost.description,
      amountCents: cost.amountCents,
    ),
  );

  /// Saves new values for the manual tip [old].
  Future<AppError?> updateTip(Tip old, NewTip tip) => _run(
    () => _repository.updateTip(old, day: tip.day, emoji: tip.emoji, title: tip.title, amountCents: tip.amountCents),
  );

  Future<AppError?> deleteCost(ManualCost cost) => _run(() => _repository.deleteCost(cost));

  Future<AppError?> deleteTip(Tip tip) => _run(() => _repository.deleteTip(tip));

  Future<AppError?> _run(Future<Object?> Function() action) async {
    try {
      await action();
      return null;
    } on AppError catch (e) {
      return e;
    }
  }

  bool isYearCollapsed(CostsTipsTab tab, int year) => _collapsed.contains('${tab.name}:$year');

  bool isMonthCollapsed(CostsTipsTab tab, int year, int month) => _collapsed.contains('${tab.name}:$year-$month');

  void toggleYear(CostsTipsTab tab, int year) => _toggle('${tab.name}:$year');

  void toggleMonth(CostsTipsTab tab, int year, int month) => _toggle('${tab.name}:$year-$month');

  void _toggle(String key) {
    if (!_collapsed.remove(key)) _collapsed.add(key);
    update();
  }

  void _onCosts(CostsSummary next) {
    if (_closed) return;
    costs = next;
    costYears = groupByMonth(mergeCosts(next), time: (e) => e.time, cents: (e) => e.cents);
    costsError = null;
    costsState = next.isEmpty ? LoadingState.empty : LoadingState.success;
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

  void _onAdmin(bool signedIn) {
    if (_closed) return;
    isAdmin = signedIn;
    update();
  }

  void _onReachable(bool reachable) {
    if (_closed) return;
    offline = !reachable;
    update();
  }

  /// The feedback and the manual costs of [costs], newest first. A manual
  /// cost has a day only; on the same day it comes after the feedback.
  static List<CostEntry> mergeCosts(CostsSummary costs) {
    final entries = <CostEntry>[
      for (final item in costs.items) FeedbackCostEntry(item),
      for (final cost in costs.manual) ManualCostEntry(cost),
    ];
    // Stable: each list is already newest first.
    mergeSort(entries, compare: (a, b) => b.time.compareTo(a.time));
    return entries;
  }

  /// [tips] by year and month in the phone's time zone, newest first.
  static List<YearGroup<Tip>> groupTips(List<Tip> tips) =>
      groupByMonth(tips, time: (t) => t.localTime, cents: (t) => t.amountCents);

  /// [rows] by the year and month of their local [time], newest first; in
  /// a month, newest first, and in their given order at the same time.
  static List<YearGroup<T>> groupByMonth<T>(
    List<T> rows, {
    required DateTime Function(T row) time,
    required int Function(T row) cents,
  }) {
    final byMonth = <(int, int), List<T>>{};
    for (final row in rows) {
      final local = time(row);
      byMonth.putIfAbsent((local.year, local.month), () => []).add(row);
    }
    final keys = byMonth.keys.toList()..sort((a, b) => a.$1 != b.$1 ? b.$1 - a.$1 : b.$2 - a.$2);
    final years = <YearGroup<T>>[];
    for (final (year, month) in keys) {
      final monthRows = byMonth[(year, month)]!;
      mergeSort(monthRows, compare: (a, b) => time(b).compareTo(time(a)));
      final entry = MonthGroup<T>(
        year: year,
        month: month,
        totalCents: monthRows.fold(0, (sum, row) => sum + cents(row)),
        rows: monthRows,
      );
      if (years.isNotEmpty && years.last.year == year) {
        final last = years.removeLast();
        years.add(
          YearGroup<T>(year: year, totalCents: last.totalCents + entry.totalCents, months: [...last.months, entry]),
        );
      } else {
        years.add(YearGroup<T>(year: year, totalCents: entry.totalCents, months: [entry]));
      }
    }
    return years;
  }
}
