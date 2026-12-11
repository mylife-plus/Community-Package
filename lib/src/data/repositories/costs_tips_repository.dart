import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api/api_client.dart';
import '../../core/api/read_response.dart';
import '../../core/api/translation_retry.dart';
import '../../core/cache/prefs_cache.dart';
import '../../core/errors/app_error.dart';
import '../models/costs_tips.dart';
import '../models/feedback_item.dart';
import 'feedback_repository.dart';

/// Costs and tips of this app (`GET /v1/costs`, `GET /v1/tips`), with the
/// 3-tier cache: memory, disk, network. Every value it resolves, saved or
/// fresh, goes to its stream.
///
/// The tips come from the Worker's cache of Stripe; the app never talks to
/// Stripe.
class CostsTipsRepository {
  CostsTipsRepository(this._api, this._cache, this._feedback) {
    _itemSubscription = _feedback.itemStream.listen(_onItem);
  }

  /// Not tuned yet. Every cache hit revalidates in the background anyway;
  /// this only limits how old saved data may be when it is shown.
  static const cacheTtl = Duration(days: 7);

  final ApiClient _api;
  final PrefsCache _cache;
  final FeedbackRepository _feedback;
  late final StreamSubscription<FeedbackItem> _itemSubscription;

  /// One quiet reload after a response with translations still on their way.
  final _translationRetry = TranslationRetry();

  List<CostCategory>? _categories;
  String? _categoriesApp;

  late final _costs = _Slot<CostsSummary>(
    path: '/costs',
    diskKey: () => 'costs_${_api.appId}_${_api.languageCode}',
    parse: CostsSummary.fromJson,
    toJson: (costs) => costs.toJson(),
    what: 'costs',
    translationPending: (costs) => costs.items.any((i) => i.translationPending),
  );

  late final _tips = _Slot<TipsSummary>(
    path: '/tips',
    diskKey: () => 'tips_${_api.appId}',
    parse: TipsSummary.fromJson,
    toJson: (tips) => tips.toJson(),
    what: 'tips',
  );

  /// The Costs tab, each time it is loaded or changes.
  Stream<CostsSummary> get costsStream => _costs.stream;

  /// The Tips tab, each time it is loaded or changes.
  Stream<TipsSummary> get tipsStream => _tips.stream;

  /// Whether the backend answered the last request.
  bool get reachable => _api.reachable;

  /// Each change of [reachable].
  Stream<bool> get reachableStream => _api.reachableStream;

  /// The Costs tab. [forceRefresh] is pull-to-refresh: it skips both
  /// caches and, on failure, throws without touching them or the stream.
  Future<CostsSummary> getCosts({bool forceRefresh = false}) => _get(_costs, forceRefresh);

  /// The Tips tab. Same rules as [getCosts]. [forceRefresh] also asks the
  /// backend to read Stripe now (at most once a minute per app); the
  /// answer's [TipsSummary.refresh] says what it did.
  Future<TipsSummary> getTips({bool forceRefresh = false}) => _get(_tips, forceRefresh);

  /// The admin's cost categories, oldest first ("🔄 Maintenance" leads).
  /// Kept in memory for this app; admin only.
  Future<List<CostCategory>> getCategories() async {
    final appId = _api.appId;
    final saved = _categories;
    if (saved != null && _categoriesApp == appId) return saved;
    final json = await _api.getJson('/admin/cost-categories', admin: true);
    final fresh = readResponse(
      () => [for (final item in json['items'] as List) CostCategory.fromJson(item as Map<String, dynamic>)],
      what: 'cost categories',
    );
    if (_api.appId == appId) {
      _categories = fresh;
      _categoriesApp = appId;
    }
    return fresh;
  }

  /// Adds a category; a name the app already has gives that category.
  Future<CostCategory> addCategory({required String? emoji, required String name}) async {
    final appId = _api.appId;
    final json = await _api.postJson('/admin/cost-categories', {'emoji': emoji, 'name': name});
    final category = readResponse(() => CostCategory.fromJson(json), what: 'cost category');
    final saved = _categories;
    if (saved != null && _categoriesApp == appId && !saved.any((c) => c.id == category.id)) {
      _categories = [...saved, category];
    }
    return category;
  }

  /// Adds a cost that belongs to no feedback. The Costs tab shows it at
  /// once, then loads again behind it.
  Future<ManualCost> addCost({
    required DateTime day,
    required int categoryId,
    required String description,
    required int amountCents,
  }) async {
    final json = await _api.postJson('/admin/costs', {
      'date': formatDay(day),
      'categoryId': categoryId,
      'description': description,
      'amountCents': amountCents,
    });
    final cost = readResponse(() => ManualCost.fromJson(json), what: 'cost');
    await _changed(_costs, (costs) {
      final manual = [...costs.manual, cost]..sort(_newestCostFirst);
      return costs.copyWith(totalCents: costs.totalCents + cost.amountCents, manual: manual);
    });
    return cost;
  }

  /// Saves new values for a cost [addCost] added. The Costs tab shows them
  /// at once, then loads again behind it.
  Future<ManualCost> updateCost(
    int id, {
    required DateTime day,
    required int categoryId,
    required String description,
    required int amountCents,
  }) async {
    final json = await _api.putJson('/admin/costs/$id', {
      'date': formatDay(day),
      'categoryId': categoryId,
      'description': description,
      'amountCents': amountCents,
    });
    final cost = readResponse(() => ManualCost.fromJson(json), what: 'cost');
    await _changed(_costs, (costs) {
      final old = costs.manual.where((c) => c.id == id).firstOrNull;
      if (old == null) return costs;
      final manual = [for (final c in costs.manual) c.id == id ? cost : c]..sort(_newestCostFirst);
      return costs.copyWith(totalCents: costs.totalCents - old.amountCents + cost.amountCents, manual: manual);
    });
    return cost;
  }

  /// Deletes a cost [addCost] added.
  Future<void> deleteCost(ManualCost cost) async {
    await _api.deleteJson('/admin/costs/${cost.id}');
    await _changed(_costs, (costs) {
      if (!costs.manual.any((c) => c.id == cost.id)) return costs;
      return costs.copyWith(
        totalCents: costs.totalCents - cost.amountCents,
        manual: [for (final c in costs.manual) if (c.id != cost.id) c],
      );
    });
  }

  /// Adds a tip given outside Stripe. The Tips tab shows it at once, then
  /// loads again behind it.
  Future<Tip> addTip({
    required DateTime day,
    required String? emoji,
    required String title,
    required int amountCents,
  }) async {
    final json = await _api.postJson('/admin/tips', {
      'date': formatDay(day),
      'emoji': emoji,
      'title': title,
      'amountCents': amountCents,
    });
    final tip = readResponse(() => Tip.fromJson(json), what: 'tip');
    await _changed(_tips, (tips) {
      final items = [...tips.items, tip]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return tips.copyWith(totalCents: tips.totalCents + tip.amountCents, items: items, refresh: null);
    });
    return tip;
  }

  /// Saves new values for a tip [addTip] added. Stripe tips can't be
  /// changed.
  Future<Tip> updateTip(
    Tip tip, {
    required DateTime day,
    required String? emoji,
    required String title,
    required int amountCents,
  }) async {
    final id = tip.id;
    if (!tip.manual || id == null) throw ArgumentError('Only manual tips can be changed');
    final json = await _api.putJson('/admin/tips/$id', {
      'date': formatDay(day),
      'emoji': emoji,
      'title': title,
      'amountCents': amountCents,
    });
    final saved = readResponse(() => Tip.fromJson(json), what: 'tip');
    await _changed(_tips, (tips) {
      final old = tips.items.where((t) => t.manual && t.id == id).firstOrNull;
      if (old == null) return tips;
      final items = [for (final t in tips.items) t.manual && t.id == id ? saved : t]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return tips.copyWith(totalCents: tips.totalCents - old.amountCents + saved.amountCents, items: items, refresh: null);
    });
    return saved;
  }

  /// Deletes a tip [addTip] added.
  Future<void> deleteTip(Tip tip) async {
    final id = tip.id;
    if (!tip.manual || id == null) throw ArgumentError('Only manual tips can be deleted');
    await _api.deleteJson('/admin/tips/$id');
    await _changed(_tips, (tips) {
      if (!tips.items.any((t) => t.manual && t.id == id)) return tips;
      return tips.copyWith(
        totalCents: tips.totalCents - tip.amountCents,
        items: [for (final t in tips.items) if (!(t.manual && t.id == id)) t],
        refresh: null,
      );
    });
  }

  /// Drops everything saved, for example when the app ID changes.
  Future<void> clearCache() async {
    _categories = null;
    _categoriesApp = null;
    for (final slot in [_costs, _tips]) {
      final key = slot.diskKey();
      slot.clear();
      await _cache.remove(key);
    }
  }

  void dispose() {
    _translationRetry.cancelAll();
    _itemSubscription.cancel();
    _costs.close();
    _tips.close();
  }

  Future<T> _get<T>(_Slot<T> slot, bool forceRefresh) async {
    final key = slot.diskKey();
    if (slot.key != key) slot.clear();

    final inMemory = slot.value;
    if (!forceRefresh && inMemory != null) {
      slot.publish(inMemory);
      unawaited(_revalidate(slot));
      return inMemory;
    }

    if (!forceRefresh) {
      final onDisk = await _readDisk(slot, key, ignoreTtl: false);
      if (onDisk != null && slot.value == null) {
        slot.set(key, onDisk);
        slot.publish(onDisk);
        unawaited(_revalidate(slot));
        return onDisk;
      }
    }

    try {
      return await _fetch(slot, refresh: forceRefresh);
    } on AppError {
      if (forceRefresh) rethrow;
      final fallback = slot.value ?? await _readDisk(slot, key, ignoreTtl: true);
      if (fallback == null) rethrow;
      slot.publish(fallback);
      return fallback;
    }
  }

  /// One request at a time per slot; callers meanwhile share it. A
  /// [refresh] (pull-to-refresh) never joins a plain request: it sends
  /// `refresh=1`, and the latest request is the one that writes. A request
  /// started before [clearCache] or a change of app or language writes
  /// nothing. An answer with translations on their way is loaded once
  /// more, quietly, unless it is that reload ([retry]).
  Future<T> _fetch<T>(_Slot<T> slot, {bool refresh = false, bool retry = false}) {
    final running = slot.request;
    if (running != null && !refresh) return running;
    final key = slot.diskKey();
    late final Future<T> request;
    request = () async {
      final json = await _api.getJson(slot.path, query: {if (refresh) 'refresh': '1'});
      final fresh = readResponse(() => slot.parse(json), what: slot.what);
      if (identical(slot.request, request) && slot.diskKey() == key) {
        slot.set(key, fresh);
        slot.publish(fresh);
        if (!retry && slot.translationPending(fresh)) {
          _translationRetry.schedule(() async {
            if (slot.diskKey() == key) await _fetch(slot, retry: true);
          });
        }
        try {
          await _cache.write(key, slot.toJson(fresh));
        } catch (e) {
          debugPrint('community: could not save ${slot.what}: $e');
        }
      }
      return fresh;
    }().whenComplete(() {
      if (identical(slot.request, request)) slot.request = null;
    });
    slot.request = request;
    return request;
  }

  /// After a successful change on the backend: what is on screen changes
  /// with [apply] at once and is saved; a request started before the
  /// change writes nothing, and the tab loads again behind it.
  Future<void> _changed<T>(_Slot<T> slot, T Function(T) apply) async {
    slot.request = null;
    final key = slot.diskKey();
    final current = slot.key == key ? slot.value : null;
    if (current != null) {
      final next = apply(current);
      slot.set(key, next);
      slot.publish(next);
      try {
        await _cache.write(key, slot.toJson(next));
      } catch (e) {
        debugPrint('community: could not save ${slot.what}: $e');
      }
    }
    unawaited(_revalidate(slot));
  }

  static int _newestCostFirst(ManualCost a, ManualCost b) {
    final byDate = b.date.compareTo(a.date);
    return byDate != 0 ? byDate : b.id - a.id;
  }

  /// Background refresh behind a cache hit. Never throws.
  Future<void> _revalidate<T>(_Slot<T> slot) async {
    try {
      await _fetch(slot);
    } on AppError catch (e) {
      debugPrint('community: ${slot.what} refresh failed: $e');
    }
  }

  Future<T?> _readDisk<T>(_Slot<T> slot, String key, {required bool ignoreTtl}) async {
    try {
      final json = await _cache.read(key, ttl: cacheTtl, ignoreTtl: ignoreTtl);
      if (json is Map<String, dynamic>) return slot.parse(json);
    } catch (e) {
      debugPrint('community: unreadable saved ${slot.what}: $e');
    }
    return null;
  }

  /// A feedback changed somewhere else (a heart, a comment, the admin's
  /// fields). A card on the Costs tab shows the new copy; a cost set,
  /// changed or cleared changes the list and total, so they load again.
  void _onItem(FeedbackItem item) {
    final costs = _costs.value;
    if (costs == null) return;
    final index = costs.items.indexWhere((i) => i.number == item.number);
    final shownCost = index < 0 ? null : costs.items[index].costCents;
    final hasCost = (item.costCents ?? 0) > 0;
    if (index < 0 && !hasCost) return;
    if (index < 0 || shownCost != item.costCents) {
      unawaited(_revalidate(_costs));
      return;
    }
    final updated = costs.copyWith(
      items: [for (final i in costs.items) i.number == item.number ? item : i],
    );
    _costs.set(_costs.key!, updated);
    _costs.publish(updated);
  }
}

/// One cached response: memory value, its disk key, the request in flight
/// and the stream.
class _Slot<T> {
  _Slot({
    required this.path,
    required this.diskKey,
    required this.parse,
    required this.toJson,
    required this.what,
    this.translationPending = _nothingPending,
  });

  static bool _nothingPending(Object? _) => false;

  final String path;
  final String Function() diskKey;
  final T Function(Map<String, dynamic>) parse;
  final Object? Function(T) toJson;
  final String what;

  /// The value has texts still being translated on the server.
  final bool Function(T) translationPending;
  final _controller = StreamController<T>.broadcast();

  T? value;
  String? key;
  Future<T>? request;

  Stream<T> get stream => _controller.stream;

  void set(String key, T value) {
    this.key = key;
    this.value = value;
  }

  void clear() {
    value = null;
    key = null;
    request = null;
  }

  void publish(T value) {
    if (!_controller.isClosed) _controller.add(value);
  }

  void close() => _controller.close();
}
