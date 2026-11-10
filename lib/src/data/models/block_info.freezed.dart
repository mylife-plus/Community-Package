// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'block_info.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BlockInfo implements DiagnosticableTreeMixin {

/// Null for a rule this version of the package doesn't know yet.
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) BlockReason? get reason; DateTime get until; BlockTarget get targetType; String get targetText;/// The blocked feedback's number, or the number of the feedback the
/// blocked comment was on.
 int get feedbackNumber;
/// Create a copy of BlockInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BlockInfoCopyWith<BlockInfo> get copyWith => _$BlockInfoCopyWithImpl<BlockInfo>(this as BlockInfo, _$identity);

  /// Serializes this BlockInfo to a JSON map.
  Map<String, dynamic> toJson();

@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  final _this = this as BlockInfo;
  properties
    ..add(DiagnosticsProperty('type', 'BlockInfo'))
    ..add(DiagnosticsProperty('reason', _this.reason))..add(DiagnosticsProperty('until', _this.until))..add(DiagnosticsProperty('targetType', _this.targetType))..add(DiagnosticsProperty('targetText', _this.targetText))..add(DiagnosticsProperty('feedbackNumber', _this.feedbackNumber));
}

@override
bool operator ==(Object other) {
  final _this = this as BlockInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BlockInfo&&(identical(other.reason, _this.reason) || other.reason == _this.reason)&&(identical(other.until, _this.until) || other.until == _this.until)&&(identical(other.targetType, _this.targetType) || other.targetType == _this.targetType)&&(identical(other.targetText, _this.targetText) || other.targetText == _this.targetText)&&(identical(other.feedbackNumber, _this.feedbackNumber) || other.feedbackNumber == _this.feedbackNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BlockInfo;
  return Object.hash(runtimeType,_this.reason,_this.until,_this.targetType,_this.targetText,_this.feedbackNumber);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  final _this = this as BlockInfo;
  return 'BlockInfo(reason: ${_this.reason}, until: ${_this.until}, targetType: ${_this.targetType}, targetText: ${_this.targetText}, feedbackNumber: ${_this.feedbackNumber})';
}


}

/// @nodoc
abstract mixin class $BlockInfoCopyWith<$Res>  {
  factory $BlockInfoCopyWith(BlockInfo value, $Res Function(BlockInfo) _then) = _$BlockInfoCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) BlockReason? reason, DateTime until, BlockTarget targetType, String targetText, int feedbackNumber
});




}
/// @nodoc
class _$BlockInfoCopyWithImpl<$Res>
    implements $BlockInfoCopyWith<$Res> {
  _$BlockInfoCopyWithImpl(this._self, this._then);

  final BlockInfo _self;
  final $Res Function(BlockInfo) _then;

/// Create a copy of BlockInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? reason = freezed,Object? until = null,Object? targetType = null,Object? targetText = null,Object? feedbackNumber = null,}) {
  return _then(BlockInfo(
reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as BlockReason?,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as DateTime,targetType: null == targetType ? _self.targetType : targetType // ignore: cast_nullable_to_non_nullable
as BlockTarget,targetText: null == targetText ? _self.targetText : targetText // ignore: cast_nullable_to_non_nullable
as String,feedbackNumber: null == feedbackNumber ? _self.feedbackNumber : feedbackNumber // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BlockInfo].
extension BlockInfoPatterns on BlockInfo {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BlockInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BlockInfo() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BlockInfo value)  $default,){
final _that = this;
switch (_that) {
case _BlockInfo():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BlockInfo value)?  $default,){
final _that = this;
switch (_that) {
case _BlockInfo() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  BlockReason? reason,  DateTime until,  BlockTarget targetType,  String targetText,  int feedbackNumber)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BlockInfo() when $default != null:
return $default(_that.reason,_that.until,_that.targetType,_that.targetText,_that.feedbackNumber);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  BlockReason? reason,  DateTime until,  BlockTarget targetType,  String targetText,  int feedbackNumber)  $default,) {final _that = this;
switch (_that) {
case _BlockInfo():
return $default(_that.reason,_that.until,_that.targetType,_that.targetText,_that.feedbackNumber);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  BlockReason? reason,  DateTime until,  BlockTarget targetType,  String targetText,  int feedbackNumber)?  $default,) {final _that = this;
switch (_that) {
case _BlockInfo() when $default != null:
return $default(_that.reason,_that.until,_that.targetType,_that.targetText,_that.feedbackNumber);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BlockInfo with DiagnosticableTreeMixin implements BlockInfo {
  const _BlockInfo({@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.reason, required this.until, required this.targetType, required this.targetText, required this.feedbackNumber});
  factory _BlockInfo.fromJson(Map<String, dynamic> json) => _$BlockInfoFromJson(json);

/// Null for a rule this version of the package doesn't know yet.
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  BlockReason? reason;
@override final  DateTime until;
@override final  BlockTarget targetType;
@override final  String targetText;
/// The blocked feedback's number, or the number of the feedback the
/// blocked comment was on.
@override final  int feedbackNumber;

/// Create a copy of BlockInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BlockInfoCopyWith<_BlockInfo> get copyWith => __$BlockInfoCopyWithImpl<_BlockInfo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BlockInfoToJson(this, );
}
@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'BlockInfo'))
    ..add(DiagnosticsProperty('reason', reason))..add(DiagnosticsProperty('until', until))..add(DiagnosticsProperty('targetType', targetType))..add(DiagnosticsProperty('targetText', targetText))..add(DiagnosticsProperty('feedbackNumber', feedbackNumber));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BlockInfo&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.until, until) || other.until == until)&&(identical(other.targetType, targetType) || other.targetType == targetType)&&(identical(other.targetText, targetText) || other.targetText == targetText)&&(identical(other.feedbackNumber, feedbackNumber) || other.feedbackNumber == feedbackNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason,until,targetType,targetText,feedbackNumber);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'BlockInfo(reason: $reason, until: $until, targetType: $targetType, targetText: $targetText, feedbackNumber: $feedbackNumber)';
}


}

/// @nodoc
abstract mixin class _$BlockInfoCopyWith<$Res> implements $BlockInfoCopyWith<$Res> {
  factory _$BlockInfoCopyWith(_BlockInfo value, $Res Function(_BlockInfo) _then) = __$BlockInfoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) BlockReason? reason, DateTime until, BlockTarget targetType, String targetText, int feedbackNumber
});




}
/// @nodoc
class __$BlockInfoCopyWithImpl<$Res>
    implements _$BlockInfoCopyWith<$Res> {
  __$BlockInfoCopyWithImpl(this._self, this._then);

  final _BlockInfo _self;
  final $Res Function(_BlockInfo) _then;

/// Create a copy of BlockInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? reason = freezed,Object? until = null,Object? targetType = null,Object? targetText = null,Object? feedbackNumber = null,}) {
  return _then(_BlockInfo(
reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as BlockReason?,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as DateTime,targetType: null == targetType ? _self.targetType : targetType // ignore: cast_nullable_to_non_nullable
as BlockTarget,targetText: null == targetText ? _self.targetText : targetText // ignore: cast_nullable_to_non_nullable
as String,feedbackNumber: null == feedbackNumber ? _self.feedbackNumber : feedbackNumber // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
