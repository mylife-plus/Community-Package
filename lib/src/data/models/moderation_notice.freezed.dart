// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'moderation_notice.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ModerationNotice implements DiagnosticableTreeMixin {

/// The notice to mark as seen; null in a `blocked` error, where the
/// server marks it itself.
 int? get id;/// Null for a rule this version of the package doesn't know yet.
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) BlockReason? get reason;/// The admin's note, or null.
 String? get note;/// When the block ends; null without a block or once it has ended.
 DateTime? get until; BlockTarget get targetType; String get targetText;/// The deleted feedback's number, or the number of the feedback the
/// deleted comment was on.
 int get feedbackNumber;/// When the deleted feedback or comment was posted. Null on notices
/// from before the backend kept it; the popup then shows only the text.
 DateTime? get postedAt;/// The deleted feedback's type; null for a comment, or a type this
/// version of the package doesn't know.
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) FeedbackType? get feedbackType;/// A deleted Problem's fields, as on its card.
 String? get description; List<String>? get steps; String? get screenPath; String? get osVersion; String? get appVersion; String? get deviceModel;
/// Create a copy of ModerationNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ModerationNoticeCopyWith<ModerationNotice> get copyWith => _$ModerationNoticeCopyWithImpl<ModerationNotice>(this as ModerationNotice, _$identity);

  /// Serializes this ModerationNotice to a JSON map.
  Map<String, dynamic> toJson();

@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  final _this = this as ModerationNotice;
  properties
    ..add(DiagnosticsProperty('type', 'ModerationNotice'))
    ..add(DiagnosticsProperty('id', _this.id))..add(DiagnosticsProperty('reason', _this.reason))..add(DiagnosticsProperty('note', _this.note))..add(DiagnosticsProperty('until', _this.until))..add(DiagnosticsProperty('targetType', _this.targetType))..add(DiagnosticsProperty('targetText', _this.targetText))..add(DiagnosticsProperty('feedbackNumber', _this.feedbackNumber))..add(DiagnosticsProperty('postedAt', _this.postedAt))..add(DiagnosticsProperty('feedbackType', _this.feedbackType))..add(DiagnosticsProperty('description', _this.description))..add(DiagnosticsProperty('steps', _this.steps))..add(DiagnosticsProperty('screenPath', _this.screenPath))..add(DiagnosticsProperty('osVersion', _this.osVersion))..add(DiagnosticsProperty('appVersion', _this.appVersion))..add(DiagnosticsProperty('deviceModel', _this.deviceModel));
}

@override
bool operator ==(Object other) {
  final _this = this as ModerationNotice;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ModerationNotice&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.reason, _this.reason) || other.reason == _this.reason)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.until, _this.until) || other.until == _this.until)&&(identical(other.targetType, _this.targetType) || other.targetType == _this.targetType)&&(identical(other.targetText, _this.targetText) || other.targetText == _this.targetText)&&(identical(other.feedbackNumber, _this.feedbackNumber) || other.feedbackNumber == _this.feedbackNumber)&&(identical(other.postedAt, _this.postedAt) || other.postedAt == _this.postedAt)&&(identical(other.feedbackType, _this.feedbackType) || other.feedbackType == _this.feedbackType)&&(identical(other.description, _this.description) || other.description == _this.description)&&const DeepCollectionEquality().equals(other.steps, _this.steps)&&(identical(other.screenPath, _this.screenPath) || other.screenPath == _this.screenPath)&&(identical(other.osVersion, _this.osVersion) || other.osVersion == _this.osVersion)&&(identical(other.appVersion, _this.appVersion) || other.appVersion == _this.appVersion)&&(identical(other.deviceModel, _this.deviceModel) || other.deviceModel == _this.deviceModel));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ModerationNotice;
  return Object.hash(runtimeType,_this.id,_this.reason,_this.note,_this.until,_this.targetType,_this.targetText,_this.feedbackNumber,_this.postedAt,_this.feedbackType,_this.description,const DeepCollectionEquality().hash(_this.steps),_this.screenPath,_this.osVersion,_this.appVersion,_this.deviceModel);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  final _this = this as ModerationNotice;
  return 'ModerationNotice(id: ${_this.id}, reason: ${_this.reason}, note: ${_this.note}, until: ${_this.until}, targetType: ${_this.targetType}, targetText: ${_this.targetText}, feedbackNumber: ${_this.feedbackNumber}, postedAt: ${_this.postedAt}, feedbackType: ${_this.feedbackType}, description: ${_this.description}, steps: ${_this.steps}, screenPath: ${_this.screenPath}, osVersion: ${_this.osVersion}, appVersion: ${_this.appVersion}, deviceModel: ${_this.deviceModel})';
}


}

/// @nodoc
abstract mixin class $ModerationNoticeCopyWith<$Res>  {
  factory $ModerationNoticeCopyWith(ModerationNotice value, $Res Function(ModerationNotice) _then) = _$ModerationNoticeCopyWithImpl;
@useResult
$Res call({
 int? id,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) BlockReason? reason, String? note, DateTime? until, BlockTarget targetType, String targetText, int feedbackNumber, DateTime? postedAt,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) FeedbackType? feedbackType, String? description, List<String>? steps, String? screenPath, String? osVersion, String? appVersion, String? deviceModel
});




}
/// @nodoc
class _$ModerationNoticeCopyWithImpl<$Res>
    implements $ModerationNoticeCopyWith<$Res> {
  _$ModerationNoticeCopyWithImpl(this._self, this._then);

  final ModerationNotice _self;
  final $Res Function(ModerationNotice) _then;

/// Create a copy of ModerationNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? reason = freezed,Object? note = freezed,Object? until = freezed,Object? targetType = null,Object? targetText = null,Object? feedbackNumber = null,Object? postedAt = freezed,Object? feedbackType = freezed,Object? description = freezed,Object? steps = freezed,Object? screenPath = freezed,Object? osVersion = freezed,Object? appVersion = freezed,Object? deviceModel = freezed,}) {
  return _then(ModerationNotice(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as BlockReason?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,until: freezed == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as DateTime?,targetType: null == targetType ? _self.targetType : targetType // ignore: cast_nullable_to_non_nullable
as BlockTarget,targetText: null == targetText ? _self.targetText : targetText // ignore: cast_nullable_to_non_nullable
as String,feedbackNumber: null == feedbackNumber ? _self.feedbackNumber : feedbackNumber // ignore: cast_nullable_to_non_nullable
as int,postedAt: freezed == postedAt ? _self.postedAt : postedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,feedbackType: freezed == feedbackType ? _self.feedbackType : feedbackType // ignore: cast_nullable_to_non_nullable
as FeedbackType?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,steps: freezed == steps ? _self.steps : steps // ignore: cast_nullable_to_non_nullable
as List<String>?,screenPath: freezed == screenPath ? _self.screenPath : screenPath // ignore: cast_nullable_to_non_nullable
as String?,osVersion: freezed == osVersion ? _self.osVersion : osVersion // ignore: cast_nullable_to_non_nullable
as String?,appVersion: freezed == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String?,deviceModel: freezed == deviceModel ? _self.deviceModel : deviceModel // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ModerationNotice].
extension ModerationNoticePatterns on ModerationNotice {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ModerationNotice value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ModerationNotice() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ModerationNotice value)  $default,){
final _that = this;
switch (_that) {
case _ModerationNotice():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ModerationNotice value)?  $default,){
final _that = this;
switch (_that) {
case _ModerationNotice() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? id, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  BlockReason? reason,  String? note,  DateTime? until,  BlockTarget targetType,  String targetText,  int feedbackNumber,  DateTime? postedAt, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  FeedbackType? feedbackType,  String? description,  List<String>? steps,  String? screenPath,  String? osVersion,  String? appVersion,  String? deviceModel)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ModerationNotice() when $default != null:
return $default(_that.id,_that.reason,_that.note,_that.until,_that.targetType,_that.targetText,_that.feedbackNumber,_that.postedAt,_that.feedbackType,_that.description,_that.steps,_that.screenPath,_that.osVersion,_that.appVersion,_that.deviceModel);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? id, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  BlockReason? reason,  String? note,  DateTime? until,  BlockTarget targetType,  String targetText,  int feedbackNumber,  DateTime? postedAt, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  FeedbackType? feedbackType,  String? description,  List<String>? steps,  String? screenPath,  String? osVersion,  String? appVersion,  String? deviceModel)  $default,) {final _that = this;
switch (_that) {
case _ModerationNotice():
return $default(_that.id,_that.reason,_that.note,_that.until,_that.targetType,_that.targetText,_that.feedbackNumber,_that.postedAt,_that.feedbackType,_that.description,_that.steps,_that.screenPath,_that.osVersion,_that.appVersion,_that.deviceModel);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? id, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  BlockReason? reason,  String? note,  DateTime? until,  BlockTarget targetType,  String targetText,  int feedbackNumber,  DateTime? postedAt, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  FeedbackType? feedbackType,  String? description,  List<String>? steps,  String? screenPath,  String? osVersion,  String? appVersion,  String? deviceModel)?  $default,) {final _that = this;
switch (_that) {
case _ModerationNotice() when $default != null:
return $default(_that.id,_that.reason,_that.note,_that.until,_that.targetType,_that.targetText,_that.feedbackNumber,_that.postedAt,_that.feedbackType,_that.description,_that.steps,_that.screenPath,_that.osVersion,_that.appVersion,_that.deviceModel);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ModerationNotice with DiagnosticableTreeMixin implements ModerationNotice {
  const _ModerationNotice({this.id, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.reason, this.note, this.until, required this.targetType, required this.targetText, required this.feedbackNumber, this.postedAt, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.feedbackType, this.description,  List<String>? steps, this.screenPath, this.osVersion, this.appVersion, this.deviceModel}): _steps = steps;
  factory _ModerationNotice.fromJson(Map<String, dynamic> json) => _$ModerationNoticeFromJson(json);

/// The notice to mark as seen; null in a `blocked` error, where the
/// server marks it itself.
@override final  int? id;
/// Null for a rule this version of the package doesn't know yet.
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  BlockReason? reason;
/// The admin's note, or null.
@override final  String? note;
/// When the block ends; null without a block or once it has ended.
@override final  DateTime? until;
@override final  BlockTarget targetType;
@override final  String targetText;
/// The deleted feedback's number, or the number of the feedback the
/// deleted comment was on.
@override final  int feedbackNumber;
/// When the deleted feedback or comment was posted. Null on notices
/// from before the backend kept it; the popup then shows only the text.
@override final  DateTime? postedAt;
/// The deleted feedback's type; null for a comment, or a type this
/// version of the package doesn't know.
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  FeedbackType? feedbackType;
/// A deleted Problem's fields, as on its card.
@override final  String? description;
 final  List<String>? _steps;
@override List<String>? get steps {
  final value = _steps;
  if (value == null) return null;
  if (_steps is EqualUnmodifiableListView) return _steps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  String? screenPath;
@override final  String? osVersion;
@override final  String? appVersion;
@override final  String? deviceModel;

/// Create a copy of ModerationNotice
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ModerationNoticeCopyWith<_ModerationNotice> get copyWith => __$ModerationNoticeCopyWithImpl<_ModerationNotice>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ModerationNoticeToJson(this, );
}
@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    properties
    ..add(DiagnosticsProperty('type', 'ModerationNotice'))
    ..add(DiagnosticsProperty('id', id))..add(DiagnosticsProperty('reason', reason))..add(DiagnosticsProperty('note', note))..add(DiagnosticsProperty('until', until))..add(DiagnosticsProperty('targetType', targetType))..add(DiagnosticsProperty('targetText', targetText))..add(DiagnosticsProperty('feedbackNumber', feedbackNumber))..add(DiagnosticsProperty('postedAt', postedAt))..add(DiagnosticsProperty('feedbackType', feedbackType))..add(DiagnosticsProperty('description', description))..add(DiagnosticsProperty('steps', steps))..add(DiagnosticsProperty('screenPath', screenPath))..add(DiagnosticsProperty('osVersion', osVersion))..add(DiagnosticsProperty('appVersion', appVersion))..add(DiagnosticsProperty('deviceModel', deviceModel));
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ModerationNotice&&(identical(other.id, id) || other.id == id)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.note, note) || other.note == note)&&(identical(other.until, until) || other.until == until)&&(identical(other.targetType, targetType) || other.targetType == targetType)&&(identical(other.targetText, targetText) || other.targetText == targetText)&&(identical(other.feedbackNumber, feedbackNumber) || other.feedbackNumber == feedbackNumber)&&(identical(other.postedAt, postedAt) || other.postedAt == postedAt)&&(identical(other.feedbackType, feedbackType) || other.feedbackType == feedbackType)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other.steps, _steps)&&(identical(other.screenPath, screenPath) || other.screenPath == screenPath)&&(identical(other.osVersion, osVersion) || other.osVersion == osVersion)&&(identical(other.appVersion, appVersion) || other.appVersion == appVersion)&&(identical(other.deviceModel, deviceModel) || other.deviceModel == deviceModel));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,reason,note,until,targetType,targetText,feedbackNumber,postedAt,feedbackType,description,const DeepCollectionEquality().hash(_steps),screenPath,osVersion,appVersion,deviceModel);
}

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
    return 'ModerationNotice(id: $id, reason: $reason, note: $note, until: $until, targetType: $targetType, targetText: $targetText, feedbackNumber: $feedbackNumber, postedAt: $postedAt, feedbackType: $feedbackType, description: $description, steps: $steps, screenPath: $screenPath, osVersion: $osVersion, appVersion: $appVersion, deviceModel: $deviceModel)';
}


}

/// @nodoc
abstract mixin class _$ModerationNoticeCopyWith<$Res> implements $ModerationNoticeCopyWith<$Res> {
  factory _$ModerationNoticeCopyWith(_ModerationNotice value, $Res Function(_ModerationNotice) _then) = __$ModerationNoticeCopyWithImpl;
@override @useResult
$Res call({
 int? id,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) BlockReason? reason, String? note, DateTime? until, BlockTarget targetType, String targetText, int feedbackNumber, DateTime? postedAt,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) FeedbackType? feedbackType, String? description, List<String>? steps, String? screenPath, String? osVersion, String? appVersion, String? deviceModel
});




}
/// @nodoc
class __$ModerationNoticeCopyWithImpl<$Res>
    implements _$ModerationNoticeCopyWith<$Res> {
  __$ModerationNoticeCopyWithImpl(this._self, this._then);

  final _ModerationNotice _self;
  final $Res Function(_ModerationNotice) _then;

/// Create a copy of ModerationNotice
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? reason = freezed,Object? note = freezed,Object? until = freezed,Object? targetType = null,Object? targetText = null,Object? feedbackNumber = null,Object? postedAt = freezed,Object? feedbackType = freezed,Object? description = freezed,Object? steps = freezed,Object? screenPath = freezed,Object? osVersion = freezed,Object? appVersion = freezed,Object? deviceModel = freezed,}) {
  return _then(_ModerationNotice(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as BlockReason?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,until: freezed == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as DateTime?,targetType: null == targetType ? _self.targetType : targetType // ignore: cast_nullable_to_non_nullable
as BlockTarget,targetText: null == targetText ? _self.targetText : targetText // ignore: cast_nullable_to_non_nullable
as String,feedbackNumber: null == feedbackNumber ? _self.feedbackNumber : feedbackNumber // ignore: cast_nullable_to_non_nullable
as int,postedAt: freezed == postedAt ? _self.postedAt : postedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,feedbackType: freezed == feedbackType ? _self.feedbackType : feedbackType // ignore: cast_nullable_to_non_nullable
as FeedbackType?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,steps: freezed == steps ? _self._steps : steps // ignore: cast_nullable_to_non_nullable
as List<String>?,screenPath: freezed == screenPath ? _self.screenPath : screenPath // ignore: cast_nullable_to_non_nullable
as String?,osVersion: freezed == osVersion ? _self.osVersion : osVersion // ignore: cast_nullable_to_non_nullable
as String?,appVersion: freezed == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String?,deviceModel: freezed == deviceModel ? _self.deviceModel : deviceModel // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
