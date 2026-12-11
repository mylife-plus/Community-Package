import 'package:freezed_annotation/freezed_annotation.dart';

import 'feedback_item.dart';

part 'costs_tips.freezed.dart';
part 'costs_tips.g.dart';

/// The Costs tab: the total, the feedback the admin set a cost on and the
/// costs the admin added on their own, each newest first.
@freezed
abstract class CostsSummary with _$CostsSummary {
  const CostsSummary._();

  const factory CostsSummary({
    required int totalCents,

    /// The currency of every amount here, the backend's one currency.
    @Default(defaultCurrency) String currency,
    @Default(<FeedbackItem>[]) List<FeedbackItem> items,

    /// Costs that belong to no feedback.
    @Default(<ManualCost>[]) List<ManualCost> manual,
  }) = _CostsSummary;

  bool get isEmpty => items.isEmpty && manual.isEmpty;

  factory CostsSummary.fromJson(Map<String, dynamic> json) => _$CostsSummaryFromJson(json);
}

/// A kind of cost, such as "🔄 Maintenance". Each app has its own.
@freezed
abstract class CostCategory with _$CostCategory {
  const factory CostCategory({required int id, required String emoji, required String name}) = _CostCategory;

  factory CostCategory.fromJson(Map<String, dynamic> json) => _$CostCategoryFromJson(json);
}

/// A cost the admin added that belongs to no feedback.
@freezed
abstract class ManualCost with _$ManualCost {
  const ManualCost._();

  const factory ManualCost({
    required int id,

    /// The calendar day, `YYYY-MM-DD`.
    required String date,
    required String description,
    required int amountCents,
    required CostCategory category,
  }) = _ManualCost;

  factory ManualCost.fromJson(Map<String, dynamic> json) => _$ManualCostFromJson(json);

  /// [date] as a day in the phone's time zone.
  DateTime get day => parseDay(date);
}

/// One tip: a completed payment through the app's Stripe Payment Link, or
/// a tip the admin added ([manual]). Nothing about the person tipping.
@freezed
abstract class Tip with _$Tip {
  const Tip._();

  const factory Tip({
    /// The product's name, for example "☕️ Coffee Tip", or the manual
    /// tip's emoji and title.
    required String name,
    required int amountCents,
    required DateTime createdAt,

    /// Only on manual tips, which the admin can delete by it.
    int? id,
    @Default(false) bool manual,

    /// A manual tip's calendar day, `YYYY-MM-DD`.
    String? date,

    /// A manual tip's emoji and title, which [name] joins.
    String? emoji,
    String? title,
  }) = _Tip;

  factory Tip.fromJson(Map<String, dynamic> json) => _$TipFromJson(json);

  /// When it was given, in the phone's time zone. A manual tip has a day
  /// only, which stays that day everywhere.
  DateTime get localTime {
    final date = this.date;
    return date == null ? createdAt.toLocal() : parseDay(date);
  }
}

/// `YYYY-MM-DD` as the start of that day in the phone's time zone.
DateTime parseDay(String date) {
  final parts = date.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

/// [day] as `YYYY-MM-DD`.
String formatDay(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

/// What a pull-to-refresh of the tips did on the backend.
enum TipsRefresh {
  /// Stripe was read just now.
  done,

  /// Stripe was read less than a minute ago, so not again.
  @JsonValue('too_soon')
  tooSoon,

  /// Stripe could not be reached; the saved tips are shown.
  failed,
}

/// The Tips tab: the total and every tip, newest first.
@freezed
abstract class TipsSummary with _$TipsSummary {
  const factory TipsSummary({
    required int totalCents,

    /// The currency of every amount here, the backend's one currency.
    @Default(defaultCurrency) String currency,
    @Default(<Tip>[]) List<Tip> items,

    /// When the backend last read Stripe for this app.
    DateTime? checkedAt,

    /// Only on a pull-to-refresh answer; never saved.
    @JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue) TipsRefresh? refresh,
  }) = _TipsSummary;

  factory TipsSummary.fromJson(Map<String, dynamic> json) => _$TipsSummaryFromJson(json);
}
