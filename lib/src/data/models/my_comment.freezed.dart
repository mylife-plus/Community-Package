// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'my_comment.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$MyComment {

 int get id;/// The top-level comment this replies to. Null for a top-level comment.
 int? get parentId; String get text; bool get edited; DateTime get createdAt; FeedbackItem get feedback;
/// Create a copy of MyComment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MyCommentCopyWith<MyComment> get copyWith => _$MyCommentCopyWithImpl<MyComment>(this as MyComment, _$identity);

  /// Serializes this MyComment to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as MyComment;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MyComment&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.parentId, _this.parentId) || other.parentId == _this.parentId)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.edited, _this.edited) || other.edited == _this.edited)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.feedback, _this.feedback) || other.feedback == _this.feedback));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MyComment;
  return Object.hash(runtimeType,_this.id,_this.parentId,_this.text,_this.edited,_this.createdAt,_this.feedback);
}

@override
String toString() {
  final _this = this as MyComment;
  return 'MyComment(id: ${_this.id}, parentId: ${_this.parentId}, text: ${_this.text}, edited: ${_this.edited}, createdAt: ${_this.createdAt}, feedback: ${_this.feedback})';
}


}

/// @nodoc
abstract mixin class $MyCommentCopyWith<$Res>  {
  factory $MyCommentCopyWith(MyComment value, $Res Function(MyComment) _then) = _$MyCommentCopyWithImpl;
@useResult
$Res call({
 int id, int? parentId, String text, bool edited, DateTime createdAt, FeedbackItem feedback
});


$FeedbackItemCopyWith<$Res> get feedback;

}
/// @nodoc
class _$MyCommentCopyWithImpl<$Res>
    implements $MyCommentCopyWith<$Res> {
  _$MyCommentCopyWithImpl(this._self, this._then);

  final MyComment _self;
  final $Res Function(MyComment) _then;

/// Create a copy of MyComment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? parentId = freezed,Object? text = null,Object? edited = null,Object? createdAt = null,Object? feedback = null,}) {
  return _then(MyComment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,parentId: freezed == parentId ? _self.parentId : parentId // ignore: cast_nullable_to_non_nullable
as int?,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,edited: null == edited ? _self.edited : edited // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,feedback: null == feedback ? _self.feedback : feedback // ignore: cast_nullable_to_non_nullable
as FeedbackItem,
  ));
}
/// Create a copy of MyComment
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FeedbackItemCopyWith<$Res> get feedback {
  
  return $FeedbackItemCopyWith<$Res>(_self.feedback, (value) {
    return _then(_self.copyWith(feedback: value));
  });
}
}


/// Adds pattern-matching-related methods to [MyComment].
extension MyCommentPatterns on MyComment {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MyComment value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MyComment() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MyComment value)  $default,){
final _that = this;
switch (_that) {
case _MyComment():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MyComment value)?  $default,){
final _that = this;
switch (_that) {
case _MyComment() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  int? parentId,  String text,  bool edited,  DateTime createdAt,  FeedbackItem feedback)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MyComment() when $default != null:
return $default(_that.id,_that.parentId,_that.text,_that.edited,_that.createdAt,_that.feedback);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  int? parentId,  String text,  bool edited,  DateTime createdAt,  FeedbackItem feedback)  $default,) {final _that = this;
switch (_that) {
case _MyComment():
return $default(_that.id,_that.parentId,_that.text,_that.edited,_that.createdAt,_that.feedback);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  int? parentId,  String text,  bool edited,  DateTime createdAt,  FeedbackItem feedback)?  $default,) {final _that = this;
switch (_that) {
case _MyComment() when $default != null:
return $default(_that.id,_that.parentId,_that.text,_that.edited,_that.createdAt,_that.feedback);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MyComment implements MyComment {
  const _MyComment({required this.id, this.parentId, required this.text, this.edited = false, required this.createdAt, required this.feedback});
  factory _MyComment.fromJson(Map<String, dynamic> json) => _$MyCommentFromJson(json);

@override final  int id;
/// The top-level comment this replies to. Null for a top-level comment.
@override final  int? parentId;
@override final  String text;
@override@JsonKey() final  bool edited;
@override final  DateTime createdAt;
@override final  FeedbackItem feedback;

/// Create a copy of MyComment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MyCommentCopyWith<_MyComment> get copyWith => __$MyCommentCopyWithImpl<_MyComment>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MyCommentToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MyComment&&(identical(other.id, id) || other.id == id)&&(identical(other.parentId, parentId) || other.parentId == parentId)&&(identical(other.text, text) || other.text == text)&&(identical(other.edited, edited) || other.edited == edited)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.feedback, feedback) || other.feedback == feedback));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,parentId,text,edited,createdAt,feedback);
}

@override
String toString() {
    return 'MyComment(id: $id, parentId: $parentId, text: $text, edited: $edited, createdAt: $createdAt, feedback: $feedback)';
}


}

/// @nodoc
abstract mixin class _$MyCommentCopyWith<$Res> implements $MyCommentCopyWith<$Res> {
  factory _$MyCommentCopyWith(_MyComment value, $Res Function(_MyComment) _then) = __$MyCommentCopyWithImpl;
@override @useResult
$Res call({
 int id, int? parentId, String text, bool edited, DateTime createdAt, FeedbackItem feedback
});


@override $FeedbackItemCopyWith<$Res> get feedback;

}
/// @nodoc
class __$MyCommentCopyWithImpl<$Res>
    implements _$MyCommentCopyWith<$Res> {
  __$MyCommentCopyWithImpl(this._self, this._then);

  final _MyComment _self;
  final $Res Function(_MyComment) _then;

/// Create a copy of MyComment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? parentId = freezed,Object? text = null,Object? edited = null,Object? createdAt = null,Object? feedback = null,}) {
  return _then(_MyComment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,parentId: freezed == parentId ? _self.parentId : parentId // ignore: cast_nullable_to_non_nullable
as int?,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,edited: null == edited ? _self.edited : edited // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,feedback: null == feedback ? _self.feedback : feedback // ignore: cast_nullable_to_non_nullable
as FeedbackItem,
  ));
}

/// Create a copy of MyComment
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FeedbackItemCopyWith<$Res> get feedback {
  
  return $FeedbackItemCopyWith<$Res>(_self.feedback, (value) {
    return _then(_self.copyWith(feedback: value));
  });
}
}


/// @nodoc
mixin _$MyCommentPage {

 List<MyComment> get items;/// Pass back as `?cursor=` for the next page. Null on the last page.
 String? get nextCursor;
/// Create a copy of MyCommentPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MyCommentPageCopyWith<MyCommentPage> get copyWith => _$MyCommentPageCopyWithImpl<MyCommentPage>(this as MyCommentPage, _$identity);

  /// Serializes this MyCommentPage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as MyCommentPage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MyCommentPage&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.nextCursor, _this.nextCursor) || other.nextCursor == _this.nextCursor));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MyCommentPage;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.items),_this.nextCursor);
}

@override
String toString() {
  final _this = this as MyCommentPage;
  return 'MyCommentPage(items: ${_this.items}, nextCursor: ${_this.nextCursor})';
}


}

/// @nodoc
abstract mixin class $MyCommentPageCopyWith<$Res>  {
  factory $MyCommentPageCopyWith(MyCommentPage value, $Res Function(MyCommentPage) _then) = _$MyCommentPageCopyWithImpl;
@useResult
$Res call({
 List<MyComment> items, String? nextCursor
});




}
/// @nodoc
class _$MyCommentPageCopyWithImpl<$Res>
    implements $MyCommentPageCopyWith<$Res> {
  _$MyCommentPageCopyWithImpl(this._self, this._then);

  final MyCommentPage _self;
  final $Res Function(MyCommentPage) _then;

/// Create a copy of MyCommentPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,Object? nextCursor = freezed,}) {
  return _then(MyCommentPage(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<MyComment>,nextCursor: freezed == nextCursor ? _self.nextCursor : nextCursor // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [MyCommentPage].
extension MyCommentPagePatterns on MyCommentPage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MyCommentPage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MyCommentPage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MyCommentPage value)  $default,){
final _that = this;
switch (_that) {
case _MyCommentPage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MyCommentPage value)?  $default,){
final _that = this;
switch (_that) {
case _MyCommentPage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<MyComment> items,  String? nextCursor)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MyCommentPage() when $default != null:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<MyComment> items,  String? nextCursor)  $default,) {final _that = this;
switch (_that) {
case _MyCommentPage():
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<MyComment> items,  String? nextCursor)?  $default,) {final _that = this;
switch (_that) {
case _MyCommentPage() when $default != null:
return $default(_that.items,_that.nextCursor);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MyCommentPage implements MyCommentPage {
  const _MyCommentPage({required  List<MyComment> items, this.nextCursor}): _items = items;
  factory _MyCommentPage.fromJson(Map<String, dynamic> json) => _$MyCommentPageFromJson(json);

 final  List<MyComment> _items;
@override List<MyComment> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

/// Pass back as `?cursor=` for the next page. Null on the last page.
@override final  String? nextCursor;

/// Create a copy of MyCommentPage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MyCommentPageCopyWith<_MyCommentPage> get copyWith => __$MyCommentPageCopyWithImpl<_MyCommentPage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MyCommentPageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MyCommentPage&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.nextCursor, nextCursor) || other.nextCursor == nextCursor));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_items),nextCursor);
}

@override
String toString() {
    return 'MyCommentPage(items: $items, nextCursor: $nextCursor)';
}


}

/// @nodoc
abstract mixin class _$MyCommentPageCopyWith<$Res> implements $MyCommentPageCopyWith<$Res> {
  factory _$MyCommentPageCopyWith(_MyCommentPage value, $Res Function(_MyCommentPage) _then) = __$MyCommentPageCopyWithImpl;
@override @useResult
$Res call({
 List<MyComment> items, String? nextCursor
});




}
/// @nodoc
class __$MyCommentPageCopyWithImpl<$Res>
    implements _$MyCommentPageCopyWith<$Res> {
  __$MyCommentPageCopyWithImpl(this._self, this._then);

  final _MyCommentPage _self;
  final $Res Function(_MyCommentPage) _then;

/// Create a copy of MyCommentPage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,Object? nextCursor = freezed,}) {
  return _then(_MyCommentPage(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<MyComment>,nextCursor: freezed == nextCursor ? _self.nextCursor : nextCursor // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
