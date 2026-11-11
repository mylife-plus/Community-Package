import 'package:freezed_annotation/freezed_annotation.dart';

import 'feedback_item.dart';

part 'costs_tips.freezed.dart';
part 'costs_tips.g.dart';

/// The Costs tab: the total and the feedback the admin set a cost on,
/// newest first.
@freezed
abstract class CostsSummary with _$CostsSummary {
  const factory CostsSummary({
    required int totalCents,
    @Default(<FeedbackItem>[]) List<FeedbackItem> items,
  }) = _CostsSummary;

  factory CostsSummary.fromJson(Map<String, dynamic> json) => _$CostsSummaryFromJson(json);
}

/// One tip: a completed payment through the app's Stripe Payment Link.
/// Nothing about the person tipping.
@freezed
abstract class Tip with _$Tip {
  const factory Tip({
    /// The product's name, for example "☕️ Coffee Tip".
    required String name,
    required int amountCents,
    required DateTime createdAt,
  }) = _Tip;

  factory Tip.fromJson(Map<String, dynamic> json) => _$TipFromJson(json);
}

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
    @Default(<Tip>[]) List<Tip> items,

    /// When the backend last read Stripe for this app.
    DateTime? checkedAt,

    /// Only on a pull-to-refresh answer; never saved.
    @JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue) TipsRefresh? refresh,
  }) = _TipsSummary;

  factory TipsSummary.fromJson(Map<String, dynamic> json) => _$TipsSummaryFromJson(json);
}
