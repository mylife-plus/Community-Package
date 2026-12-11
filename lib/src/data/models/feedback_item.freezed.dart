// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'feedback_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$FeedbackItem {

/// Per-app number, shown as #21.
 int get number; FeedbackType get type; String get text;/// The author's app language.
 String get lang;@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) FeedbackStatus? get status; int? get costCents;/// The currency of [costCents], the backend's one currency.
 String get currency; String? get githubUrl;/// Problems only, for example `Inventory > Sell Item > Add Item`.
 String? get screenPath;/// Problems only: steps to reproduce.
 List<String>? get steps;/// Problems only: what went wrong, if the author said. [text] then
/// starts with it, followed by the steps.
 String? get description; String? get osVersion; String? get appVersion; String? get deviceModel; int get reactionCount; int get commentCount;/// The current user reacted with a heart.
 bool get reacted;/// The current user wrote it.
 bool get isMine;/// Posted while signed in as the admin. The admin can't block it.
 bool get isAdmin;/// The current user's own feedback has news since they last opened it:
/// comments from someone else ([unreadComments]) or a new status
/// ([unreadStatus]). Always false on anyone else's.
 bool get unread; bool get unreadComments; bool get unreadStatus; DateTime get createdAt; DateTime get updatedAt;/// The texts in the reader's app language. Null shows the original:
/// the reader's language is the author's, or it isn't translated (yet).
 FeedbackTranslation? get translation;/// Still being translated on the server. One quiet reload follows.
 bool get translationPending;
/// Create a copy of FeedbackItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FeedbackItemCopyWith<FeedbackItem> get copyWith => _$FeedbackItemCopyWithImpl<FeedbackItem>(this as FeedbackItem, _$identity);

  /// Serializes this FeedbackItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as FeedbackItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FeedbackItem&&(identical(other.number, _this.number) || other.number == _this.number)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.lang, _this.lang) || other.lang == _this.lang)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.costCents, _this.costCents) || other.costCents == _this.costCents)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.githubUrl, _this.githubUrl) || other.githubUrl == _this.githubUrl)&&(identical(other.screenPath, _this.screenPath) || other.screenPath == _this.screenPath)&&const DeepCollectionEquality().equals(other.steps, _this.steps)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.osVersion, _this.osVersion) || other.osVersion == _this.osVersion)&&(identical(other.appVersion, _this.appVersion) || other.appVersion == _this.appVersion)&&(identical(other.deviceModel, _this.deviceModel) || other.deviceModel == _this.deviceModel)&&(identical(other.reactionCount, _this.reactionCount) || other.reactionCount == _this.reactionCount)&&(identical(other.commentCount, _this.commentCount) || other.commentCount == _this.commentCount)&&(identical(other.reacted, _this.reacted) || other.reacted == _this.reacted)&&(identical(other.isMine, _this.isMine) || other.isMine == _this.isMine)&&(identical(other.isAdmin, _this.isAdmin) || other.isAdmin == _this.isAdmin)&&(identical(other.unread, _this.unread) || other.unread == _this.unread)&&(identical(other.unreadComments, _this.unreadComments) || other.unreadComments == _this.unreadComments)&&(identical(other.unreadStatus, _this.unreadStatus) || other.unreadStatus == _this.unreadStatus)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.translation, _this.translation) || other.translation == _this.translation)&&(identical(other.translationPending, _this.translationPending) || other.translationPending == _this.translationPending));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FeedbackItem;
  return Object.hashAll([runtimeType,_this.number,_this.type,_this.text,_this.lang,_this.status,_this.costCents,_this.currency,_this.githubUrl,_this.screenPath,const DeepCollectionEquality().hash(_this.steps),_this.description,_this.osVersion,_this.appVersion,_this.deviceModel,_this.reactionCount,_this.commentCount,_this.reacted,_this.isMine,_this.isAdmin,_this.unread,_this.unreadComments,_this.unreadStatus,_this.createdAt,_this.updatedAt,_this.translation,_this.translationPending]);
}

@override
String toString() {
  final _this = this as FeedbackItem;
  return 'FeedbackItem(number: ${_this.number}, type: ${_this.type}, text: ${_this.text}, lang: ${_this.lang}, status: ${_this.status}, costCents: ${_this.costCents}, currency: ${_this.currency}, githubUrl: ${_this.githubUrl}, screenPath: ${_this.screenPath}, steps: ${_this.steps}, description: ${_this.description}, osVersion: ${_this.osVersion}, appVersion: ${_this.appVersion}, deviceModel: ${_this.deviceModel}, reactionCount: ${_this.reactionCount}, commentCount: ${_this.commentCount}, reacted: ${_this.reacted}, isMine: ${_this.isMine}, isAdmin: ${_this.isAdmin}, unread: ${_this.unread}, unreadComments: ${_this.unreadComments}, unreadStatus: ${_this.unreadStatus}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, translation: ${_this.translation}, translationPending: ${_this.translationPending})';
}


}

/// @nodoc
abstract mixin class $FeedbackItemCopyWith<$Res>  {
  factory $FeedbackItemCopyWith(FeedbackItem value, $Res Function(FeedbackItem) _then) = _$FeedbackItemCopyWithImpl;
@useResult
$Res call({
 int number, FeedbackType type, String text, String lang,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) FeedbackStatus? status, int? costCents, String currency, String? githubUrl, String? screenPath, List<String>? steps, String? description, String? osVersion, String? appVersion, String? deviceModel, int reactionCount, int commentCount, bool reacted, bool isMine, bool isAdmin, bool unread, bool unreadComments, bool unreadStatus, DateTime createdAt, DateTime updatedAt, FeedbackTranslation? translation, bool translationPending
});


$FeedbackTranslationCopyWith<$Res>? get translation;

}
/// @nodoc
class _$FeedbackItemCopyWithImpl<$Res>
    implements $FeedbackItemCopyWith<$Res> {
  _$FeedbackItemCopyWithImpl(this._self, this._then);

  final FeedbackItem _self;
  final $Res Function(FeedbackItem) _then;

/// Create a copy of FeedbackItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? number = null,Object? type = null,Object? text = null,Object? lang = null,Object? status = freezed,Object? costCents = freezed,Object? currency = null,Object? githubUrl = freezed,Object? screenPath = freezed,Object? steps = freezed,Object? description = freezed,Object? osVersion = freezed,Object? appVersion = freezed,Object? deviceModel = freezed,Object? reactionCount = null,Object? commentCount = null,Object? reacted = null,Object? isMine = null,Object? isAdmin = null,Object? unread = null,Object? unreadComments = null,Object? unreadStatus = null,Object? createdAt = null,Object? updatedAt = null,Object? translation = freezed,Object? translationPending = null,}) {
  return _then(FeedbackItem(
number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as FeedbackType,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,lang: null == lang ? _self.lang : lang // ignore: cast_nullable_to_non_nullable
as String,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as FeedbackStatus?,costCents: freezed == costCents ? _self.costCents : costCents // ignore: cast_nullable_to_non_nullable
as int?,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,githubUrl: freezed == githubUrl ? _self.githubUrl : githubUrl // ignore: cast_nullable_to_non_nullable
as String?,screenPath: freezed == screenPath ? _self.screenPath : screenPath // ignore: cast_nullable_to_non_nullable
as String?,steps: freezed == steps ? _self.steps : steps // ignore: cast_nullable_to_non_nullable
as List<String>?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,osVersion: freezed == osVersion ? _self.osVersion : osVersion // ignore: cast_nullable_to_non_nullable
as String?,appVersion: freezed == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String?,deviceModel: freezed == deviceModel ? _self.deviceModel : deviceModel // ignore: cast_nullable_to_non_nullable
as String?,reactionCount: null == reactionCount ? _self.reactionCount : reactionCount // ignore: cast_nullable_to_non_nullable
as int,commentCount: null == commentCount ? _self.commentCount : commentCount // ignore: cast_nullable_to_non_nullable
as int,reacted: null == reacted ? _self.reacted : reacted // ignore: cast_nullable_to_non_nullable
as bool,isMine: null == isMine ? _self.isMine : isMine // ignore: cast_nullable_to_non_nullable
as bool,isAdmin: null == isAdmin ? _self.isAdmin : isAdmin // ignore: cast_nullable_to_non_nullable
as bool,unread: null == unread ? _self.unread : unread // ignore: cast_nullable_to_non_nullable
as bool,unreadComments: null == unreadComments ? _self.unreadComments : unreadComments // ignore: cast_nullable_to_non_nullable
as bool,unreadStatus: null == unreadStatus ? _self.unreadStatus : unreadStatus // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,translation: freezed == translation ? _self.translation : translation // ignore: cast_nullable_to_non_nullable
as FeedbackTranslation?,translationPending: null == translationPending ? _self.translationPending : translationPending // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of FeedbackItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FeedbackTranslationCopyWith<$Res>? get translation {
    if (_self.translation == null) {
    return null;
  }

  return $FeedbackTranslationCopyWith<$Res>(_self.translation!, (value) {
    return _then(_self.copyWith(translation: value));
  });
}
}


/// Adds pattern-matching-related methods to [FeedbackItem].
extension FeedbackItemPatterns on FeedbackItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FeedbackItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FeedbackItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FeedbackItem value)  $default,){
final _that = this;
switch (_that) {
case _FeedbackItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FeedbackItem value)?  $default,){
final _that = this;
switch (_that) {
case _FeedbackItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int number,  FeedbackType type,  String text,  String lang, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  FeedbackStatus? status,  int? costCents,  String currency,  String? githubUrl,  String? screenPath,  List<String>? steps,  String? description,  String? osVersion,  String? appVersion,  String? deviceModel,  int reactionCount,  int commentCount,  bool reacted,  bool isMine,  bool isAdmin,  bool unread,  bool unreadComments,  bool unreadStatus,  DateTime createdAt,  DateTime updatedAt,  FeedbackTranslation? translation,  bool translationPending)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FeedbackItem() when $default != null:
return $default(_that.number,_that.type,_that.text,_that.lang,_that.status,_that.costCents,_that.currency,_that.githubUrl,_that.screenPath,_that.steps,_that.description,_that.osVersion,_that.appVersion,_that.deviceModel,_that.reactionCount,_that.commentCount,_that.reacted,_that.isMine,_that.isAdmin,_that.unread,_that.unreadComments,_that.unreadStatus,_that.createdAt,_that.updatedAt,_that.translation,_that.translationPending);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int number,  FeedbackType type,  String text,  String lang, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  FeedbackStatus? status,  int? costCents,  String currency,  String? githubUrl,  String? screenPath,  List<String>? steps,  String? description,  String? osVersion,  String? appVersion,  String? deviceModel,  int reactionCount,  int commentCount,  bool reacted,  bool isMine,  bool isAdmin,  bool unread,  bool unreadComments,  bool unreadStatus,  DateTime createdAt,  DateTime updatedAt,  FeedbackTranslation? translation,  bool translationPending)  $default,) {final _that = this;
switch (_that) {
case _FeedbackItem():
return $default(_that.number,_that.type,_that.text,_that.lang,_that.status,_that.costCents,_that.currency,_that.githubUrl,_that.screenPath,_that.steps,_that.description,_that.osVersion,_that.appVersion,_that.deviceModel,_that.reactionCount,_that.commentCount,_that.reacted,_that.isMine,_that.isAdmin,_that.unread,_that.unreadComments,_that.unreadStatus,_that.createdAt,_that.updatedAt,_that.translation,_that.translationPending);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int number,  FeedbackType type,  String text,  String lang, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  FeedbackStatus? status,  int? costCents,  String currency,  String? githubUrl,  String? screenPath,  List<String>? steps,  String? description,  String? osVersion,  String? appVersion,  String? deviceModel,  int reactionCount,  int commentCount,  bool reacted,  bool isMine,  bool isAdmin,  bool unread,  bool unreadComments,  bool unreadStatus,  DateTime createdAt,  DateTime updatedAt,  FeedbackTranslation? translation,  bool translationPending)?  $default,) {final _that = this;
switch (_that) {
case _FeedbackItem() when $default != null:
return $default(_that.number,_that.type,_that.text,_that.lang,_that.status,_that.costCents,_that.currency,_that.githubUrl,_that.screenPath,_that.steps,_that.description,_that.osVersion,_that.appVersion,_that.deviceModel,_that.reactionCount,_that.commentCount,_that.reacted,_that.isMine,_that.isAdmin,_that.unread,_that.unreadComments,_that.unreadStatus,_that.createdAt,_that.updatedAt,_that.translation,_that.translationPending);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FeedbackItem implements FeedbackItem {
  const _FeedbackItem({required this.number, required this.type, required this.text, required this.lang, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.status, this.costCents, this.currency = defaultCurrency, this.githubUrl, this.screenPath,  List<String>? steps, this.description, this.osVersion, this.appVersion, this.deviceModel, this.reactionCount = 0, this.commentCount = 0, this.reacted = false, this.isMine = false, this.isAdmin = false, this.unread = false, this.unreadComments = false, this.unreadStatus = false, required this.createdAt, required this.updatedAt, this.translation, this.translationPending = false}): _steps = steps;
  factory _FeedbackItem.fromJson(Map<String, dynamic> json) => _$FeedbackItemFromJson(json);

/// Per-app number, shown as #21.
@override final  int number;
@override final  FeedbackType type;
@override final  String text;
/// The author's app language.
@override final  String lang;
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  FeedbackStatus? status;
@override final  int? costCents;
/// The currency of [costCents], the backend's one currency.
@override@JsonKey() final  String currency;
@override final  String? githubUrl;
/// Problems only, for example `Inventory > Sell Item > Add Item`.
@override final  String? screenPath;
/// Problems only: steps to reproduce.
 final  List<String>? _steps;
/// Problems only: steps to reproduce.
@override List<String>? get steps {
  final value = _steps;
  if (value == null) return null;
  if (_steps is EqualUnmodifiableListView) return _steps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// Problems only: what went wrong, if the author said. [text] then
/// starts with it, followed by the steps.
@override final  String? description;
@override final  String? osVersion;
@override final  String? appVersion;
@override final  String? deviceModel;
@override@JsonKey() final  int reactionCount;
@override@JsonKey() final  int commentCount;
/// The current user reacted with a heart.
@override@JsonKey() final  bool reacted;
/// The current user wrote it.
@override@JsonKey() final  bool isMine;
/// Posted while signed in as the admin. The admin can't block it.
@override@JsonKey() final  bool isAdmin;
/// The current user's own feedback has news since they last opened it:
/// comments from someone else ([unreadComments]) or a new status
/// ([unreadStatus]). Always false on anyone else's.
@override@JsonKey() final  bool unread;
@override@JsonKey() final  bool unreadComments;
@override@JsonKey() final  bool unreadStatus;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;
/// The texts in the reader's app language. Null shows the original:
/// the reader's language is the author's, or it isn't translated (yet).
@override final  FeedbackTranslation? translation;
/// Still being translated on the server. One quiet reload follows.
@override@JsonKey() final  bool translationPending;

/// Create a copy of FeedbackItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FeedbackItemCopyWith<_FeedbackItem> get copyWith => __$FeedbackItemCopyWithImpl<_FeedbackItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FeedbackItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FeedbackItem&&(identical(other.number, number) || other.number == number)&&(identical(other.type, type) || other.type == type)&&(identical(other.text, text) || other.text == text)&&(identical(other.lang, lang) || other.lang == lang)&&(identical(other.status, status) || other.status == status)&&(identical(other.costCents, costCents) || other.costCents == costCents)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.githubUrl, githubUrl) || other.githubUrl == githubUrl)&&(identical(other.screenPath, screenPath) || other.screenPath == screenPath)&&const DeepCollectionEquality().equals(other.steps, _steps)&&(identical(other.description, description) || other.description == description)&&(identical(other.osVersion, osVersion) || other.osVersion == osVersion)&&(identical(other.appVersion, appVersion) || other.appVersion == appVersion)&&(identical(other.deviceModel, deviceModel) || other.deviceModel == deviceModel)&&(identical(other.reactionCount, reactionCount) || other.reactionCount == reactionCount)&&(identical(other.commentCount, commentCount) || other.commentCount == commentCount)&&(identical(other.reacted, reacted) || other.reacted == reacted)&&(identical(other.isMine, isMine) || other.isMine == isMine)&&(identical(other.isAdmin, isAdmin) || other.isAdmin == isAdmin)&&(identical(other.unread, unread) || other.unread == unread)&&(identical(other.unreadComments, unreadComments) || other.unreadComments == unreadComments)&&(identical(other.unreadStatus, unreadStatus) || other.unreadStatus == unreadStatus)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.translation, translation) || other.translation == translation)&&(identical(other.translationPending, translationPending) || other.translationPending == translationPending));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,number,type,text,lang,status,costCents,currency,githubUrl,screenPath,const DeepCollectionEquality().hash(_steps),description,osVersion,appVersion,deviceModel,reactionCount,commentCount,reacted,isMine,isAdmin,unread,unreadComments,unreadStatus,createdAt,updatedAt,translation,translationPending]);
}

@override
String toString() {
    return 'FeedbackItem(number: $number, type: $type, text: $text, lang: $lang, status: $status, costCents: $costCents, currency: $currency, githubUrl: $githubUrl, screenPath: $screenPath, steps: $steps, description: $description, osVersion: $osVersion, appVersion: $appVersion, deviceModel: $deviceModel, reactionCount: $reactionCount, commentCount: $commentCount, reacted: $reacted, isMine: $isMine, isAdmin: $isAdmin, unread: $unread, unreadComments: $unreadComments, unreadStatus: $unreadStatus, createdAt: $createdAt, updatedAt: $updatedAt, translation: $translation, translationPending: $translationPending)';
}


}

/// @nodoc
abstract mixin class _$FeedbackItemCopyWith<$Res> implements $FeedbackItemCopyWith<$Res> {
  factory _$FeedbackItemCopyWith(_FeedbackItem value, $Res Function(_FeedbackItem) _then) = __$FeedbackItemCopyWithImpl;
@override @useResult
$Res call({
 int number, FeedbackType type, String text, String lang,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) FeedbackStatus? status, int? costCents, String currency, String? githubUrl, String? screenPath, List<String>? steps, String? description, String? osVersion, String? appVersion, String? deviceModel, int reactionCount, int commentCount, bool reacted, bool isMine, bool isAdmin, bool unread, bool unreadComments, bool unreadStatus, DateTime createdAt, DateTime updatedAt, FeedbackTranslation? translation, bool translationPending
});


@override $FeedbackTranslationCopyWith<$Res>? get translation;

}
/// @nodoc
class __$FeedbackItemCopyWithImpl<$Res>
    implements _$FeedbackItemCopyWith<$Res> {
  __$FeedbackItemCopyWithImpl(this._self, this._then);

  final _FeedbackItem _self;
  final $Res Function(_FeedbackItem) _then;

/// Create a copy of FeedbackItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? number = null,Object? type = null,Object? text = null,Object? lang = null,Object? status = freezed,Object? costCents = freezed,Object? currency = null,Object? githubUrl = freezed,Object? screenPath = freezed,Object? steps = freezed,Object? description = freezed,Object? osVersion = freezed,Object? appVersion = freezed,Object? deviceModel = freezed,Object? reactionCount = null,Object? commentCount = null,Object? reacted = null,Object? isMine = null,Object? isAdmin = null,Object? unread = null,Object? unreadComments = null,Object? unreadStatus = null,Object? createdAt = null,Object? updatedAt = null,Object? translation = freezed,Object? translationPending = null,}) {
  return _then(_FeedbackItem(
number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as FeedbackType,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,lang: null == lang ? _self.lang : lang // ignore: cast_nullable_to_non_nullable
as String,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as FeedbackStatus?,costCents: freezed == costCents ? _self.costCents : costCents // ignore: cast_nullable_to_non_nullable
as int?,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,githubUrl: freezed == githubUrl ? _self.githubUrl : githubUrl // ignore: cast_nullable_to_non_nullable
as String?,screenPath: freezed == screenPath ? _self.screenPath : screenPath // ignore: cast_nullable_to_non_nullable
as String?,steps: freezed == steps ? _self._steps : steps // ignore: cast_nullable_to_non_nullable
as List<String>?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,osVersion: freezed == osVersion ? _self.osVersion : osVersion // ignore: cast_nullable_to_non_nullable
as String?,appVersion: freezed == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String?,deviceModel: freezed == deviceModel ? _self.deviceModel : deviceModel // ignore: cast_nullable_to_non_nullable
as String?,reactionCount: null == reactionCount ? _self.reactionCount : reactionCount // ignore: cast_nullable_to_non_nullable
as int,commentCount: null == commentCount ? _self.commentCount : commentCount // ignore: cast_nullable_to_non_nullable
as int,reacted: null == reacted ? _self.reacted : reacted // ignore: cast_nullable_to_non_nullable
as bool,isMine: null == isMine ? _self.isMine : isMine // ignore: cast_nullable_to_non_nullable
as bool,isAdmin: null == isAdmin ? _self.isAdmin : isAdmin // ignore: cast_nullable_to_non_nullable
as bool,unread: null == unread ? _self.unread : unread // ignore: cast_nullable_to_non_nullable
as bool,unreadComments: null == unreadComments ? _self.unreadComments : unreadComments // ignore: cast_nullable_to_non_nullable
as bool,unreadStatus: null == unreadStatus ? _self.unreadStatus : unreadStatus // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,translation: freezed == translation ? _self.translation : translation // ignore: cast_nullable_to_non_nullable
as FeedbackTranslation?,translationPending: null == translationPending ? _self.translationPending : translationPending // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of FeedbackItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FeedbackTranslationCopyWith<$Res>? get translation {
    if (_self.translation == null) {
    return null;
  }

  return $FeedbackTranslationCopyWith<$Res>(_self.translation!, (value) {
    return _then(_self.copyWith(translation: value));
  });
}
}


/// @nodoc
mixin _$FeedbackTranslation {

 String get text;/// Problems only, when the author gave one.
 String? get description;/// Problems only.
 List<String>? get steps;
/// Create a copy of FeedbackTranslation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FeedbackTranslationCopyWith<FeedbackTranslation> get copyWith => _$FeedbackTranslationCopyWithImpl<FeedbackTranslation>(this as FeedbackTranslation, _$identity);

  /// Serializes this FeedbackTranslation to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as FeedbackTranslation;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FeedbackTranslation&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.description, _this.description) || other.description == _this.description)&&const DeepCollectionEquality().equals(other.steps, _this.steps));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FeedbackTranslation;
  return Object.hash(runtimeType,_this.text,_this.description,const DeepCollectionEquality().hash(_this.steps));
}

@override
String toString() {
  final _this = this as FeedbackTranslation;
  return 'FeedbackTranslation(text: ${_this.text}, description: ${_this.description}, steps: ${_this.steps})';
}


}

/// @nodoc
abstract mixin class $FeedbackTranslationCopyWith<$Res>  {
  factory $FeedbackTranslationCopyWith(FeedbackTranslation value, $Res Function(FeedbackTranslation) _then) = _$FeedbackTranslationCopyWithImpl;
@useResult
$Res call({
 String text, String? description, List<String>? steps
});




}
/// @nodoc
class _$FeedbackTranslationCopyWithImpl<$Res>
    implements $FeedbackTranslationCopyWith<$Res> {
  _$FeedbackTranslationCopyWithImpl(this._self, this._then);

  final FeedbackTranslation _self;
  final $Res Function(FeedbackTranslation) _then;

/// Create a copy of FeedbackTranslation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? text = null,Object? description = freezed,Object? steps = freezed,}) {
  return _then(FeedbackTranslation(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,steps: freezed == steps ? _self.steps : steps // ignore: cast_nullable_to_non_nullable
as List<String>?,
  ));
}

}


/// Adds pattern-matching-related methods to [FeedbackTranslation].
extension FeedbackTranslationPatterns on FeedbackTranslation {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FeedbackTranslation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FeedbackTranslation() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FeedbackTranslation value)  $default,){
final _that = this;
switch (_that) {
case _FeedbackTranslation():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FeedbackTranslation value)?  $default,){
final _that = this;
switch (_that) {
case _FeedbackTranslation() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String text,  String? description,  List<String>? steps)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FeedbackTranslation() when $default != null:
return $default(_that.text,_that.description,_that.steps);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String text,  String? description,  List<String>? steps)  $default,) {final _that = this;
switch (_that) {
case _FeedbackTranslation():
return $default(_that.text,_that.description,_that.steps);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String text,  String? description,  List<String>? steps)?  $default,) {final _that = this;
switch (_that) {
case _FeedbackTranslation() when $default != null:
return $default(_that.text,_that.description,_that.steps);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FeedbackTranslation implements FeedbackTranslation {
  const _FeedbackTranslation({required this.text, this.description,  List<String>? steps}): _steps = steps;
  factory _FeedbackTranslation.fromJson(Map<String, dynamic> json) => _$FeedbackTranslationFromJson(json);

@override final  String text;
/// Problems only, when the author gave one.
@override final  String? description;
/// Problems only.
 final  List<String>? _steps;
/// Problems only.
@override List<String>? get steps {
  final value = _steps;
  if (value == null) return null;
  if (_steps is EqualUnmodifiableListView) return _steps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of FeedbackTranslation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FeedbackTranslationCopyWith<_FeedbackTranslation> get copyWith => __$FeedbackTranslationCopyWithImpl<_FeedbackTranslation>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FeedbackTranslationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FeedbackTranslation&&(identical(other.text, text) || other.text == text)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other.steps, _steps));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,text,description,const DeepCollectionEquality().hash(_steps));
}

@override
String toString() {
    return 'FeedbackTranslation(text: $text, description: $description, steps: $steps)';
}


}

/// @nodoc
abstract mixin class _$FeedbackTranslationCopyWith<$Res> implements $FeedbackTranslationCopyWith<$Res> {
  factory _$FeedbackTranslationCopyWith(_FeedbackTranslation value, $Res Function(_FeedbackTranslation) _then) = __$FeedbackTranslationCopyWithImpl;
@override @useResult
$Res call({
 String text, String? description, List<String>? steps
});




}
/// @nodoc
class __$FeedbackTranslationCopyWithImpl<$Res>
    implements _$FeedbackTranslationCopyWith<$Res> {
  __$FeedbackTranslationCopyWithImpl(this._self, this._then);

  final _FeedbackTranslation _self;
  final $Res Function(_FeedbackTranslation) _then;

/// Create a copy of FeedbackTranslation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? text = null,Object? description = freezed,Object? steps = freezed,}) {
  return _then(_FeedbackTranslation(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,steps: freezed == steps ? _self._steps : steps // ignore: cast_nullable_to_non_nullable
as List<String>?,
  ));
}


}


/// @nodoc
mixin _$FeedbackPage {

 List<FeedbackItem> get items;/// Pass back as `?cursor=` for the next page. Null on the last page.
 String? get nextCursor;
/// Create a copy of FeedbackPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FeedbackPageCopyWith<FeedbackPage> get copyWith => _$FeedbackPageCopyWithImpl<FeedbackPage>(this as FeedbackPage, _$identity);

  /// Serializes this FeedbackPage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as FeedbackPage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FeedbackPage&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.nextCursor, _this.nextCursor) || other.nextCursor == _this.nextCursor));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FeedbackPage;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.items),_this.nextCursor);
}

@override
String toString() {
  final _this = this as FeedbackPage;
  return 'FeedbackPage(items: ${_this.items}, nextCursor: ${_this.nextCursor})';
}


}

/// @nodoc
abstract mixin class $FeedbackPageCopyWith<$Res>  {
  factory $FeedbackPageCopyWith(FeedbackPage value, $Res Function(FeedbackPage) _then) = _$FeedbackPageCopyWithImpl;
@useResult
$Res call({
 List<FeedbackItem> items, String? nextCursor
});




}
/// @nodoc
class _$FeedbackPageCopyWithImpl<$Res>
    implements $FeedbackPageCopyWith<$Res> {
  _$FeedbackPageCopyWithImpl(this._self, this._then);

  final FeedbackPage _self;
  final $Res Function(FeedbackPage) _then;

/// Create a copy of FeedbackPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,Object? nextCursor = freezed,}) {
  return _then(FeedbackPage(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<FeedbackItem>,nextCursor: freezed == nextCursor ? _self.nextCursor : nextCursor // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [FeedbackPage].
extension FeedbackPagePatterns on FeedbackPage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FeedbackPage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FeedbackPage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FeedbackPage value)  $default,){
final _that = this;
switch (_that) {
case _FeedbackPage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FeedbackPage value)?  $default,){
final _that = this;
switch (_that) {
case _FeedbackPage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<FeedbackItem> items,  String? nextCursor)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FeedbackPage() when $default != null:
return $default(_that.items,_that.nextCursor);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<FeedbackItem> items,  String? nextCursor)  $default,) {final _that = this;
switch (_that) {
case _FeedbackPage():
return $default(_that.items,_that.nextCursor);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<FeedbackItem> items,  String? nextCursor)?  $default,) {final _that = this;
switch (_that) {
case _FeedbackPage() when $default != null:
return $default(_that.items,_that.nextCursor);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FeedbackPage implements FeedbackPage {
  const _FeedbackPage({required  List<FeedbackItem> items, this.nextCursor}): _items = items;
  factory _FeedbackPage.fromJson(Map<String, dynamic> json) => _$FeedbackPageFromJson(json);

 final  List<FeedbackItem> _items;
@override List<FeedbackItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

/// Pass back as `?cursor=` for the next page. Null on the last page.
@override final  String? nextCursor;

/// Create a copy of FeedbackPage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FeedbackPageCopyWith<_FeedbackPage> get copyWith => __$FeedbackPageCopyWithImpl<_FeedbackPage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FeedbackPageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FeedbackPage&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.nextCursor, nextCursor) || other.nextCursor == nextCursor));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_items),nextCursor);
}

@override
String toString() {
    return 'FeedbackPage(items: $items, nextCursor: $nextCursor)';
}


}

/// @nodoc
abstract mixin class _$FeedbackPageCopyWith<$Res> implements $FeedbackPageCopyWith<$Res> {
  factory _$FeedbackPageCopyWith(_FeedbackPage value, $Res Function(_FeedbackPage) _then) = __$FeedbackPageCopyWithImpl;
@override @useResult
$Res call({
 List<FeedbackItem> items, String? nextCursor
});




}
/// @nodoc
class __$FeedbackPageCopyWithImpl<$Res>
    implements _$FeedbackPageCopyWith<$Res> {
  __$FeedbackPageCopyWithImpl(this._self, this._then);

  final _FeedbackPage _self;
  final $Res Function(_FeedbackPage) _then;

/// Create a copy of FeedbackPage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,Object? nextCursor = freezed,}) {
  return _then(_FeedbackPage(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<FeedbackItem>,nextCursor: freezed == nextCursor ? _self.nextCursor : nextCursor // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
