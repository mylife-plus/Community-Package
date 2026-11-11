// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'costs_tips.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CostsSummary {

 int get totalCents; List<FeedbackItem> get items;
/// Create a copy of CostsSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CostsSummaryCopyWith<CostsSummary> get copyWith => _$CostsSummaryCopyWithImpl<CostsSummary>(this as CostsSummary, _$identity);

  /// Serializes this CostsSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CostsSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CostsSummary&&(identical(other.totalCents, _this.totalCents) || other.totalCents == _this.totalCents)&&const DeepCollectionEquality().equals(other.items, _this.items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CostsSummary;
  return Object.hash(runtimeType,_this.totalCents,const DeepCollectionEquality().hash(_this.items));
}

@override
String toString() {
  final _this = this as CostsSummary;
  return 'CostsSummary(totalCents: ${_this.totalCents}, items: ${_this.items})';
}


}

/// @nodoc
abstract mixin class $CostsSummaryCopyWith<$Res>  {
  factory $CostsSummaryCopyWith(CostsSummary value, $Res Function(CostsSummary) _then) = _$CostsSummaryCopyWithImpl;
@useResult
$Res call({
 int totalCents, List<FeedbackItem> items
});




}
/// @nodoc
class _$CostsSummaryCopyWithImpl<$Res>
    implements $CostsSummaryCopyWith<$Res> {
  _$CostsSummaryCopyWithImpl(this._self, this._then);

  final CostsSummary _self;
  final $Res Function(CostsSummary) _then;

/// Create a copy of CostsSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? totalCents = null,Object? items = null,}) {
  return _then(CostsSummary(
totalCents: null == totalCents ? _self.totalCents : totalCents // ignore: cast_nullable_to_non_nullable
as int,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<FeedbackItem>,
  ));
}

}


/// Adds pattern-matching-related methods to [CostsSummary].
extension CostsSummaryPatterns on CostsSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CostsSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CostsSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CostsSummary value)  $default,){
final _that = this;
switch (_that) {
case _CostsSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CostsSummary value)?  $default,){
final _that = this;
switch (_that) {
case _CostsSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int totalCents,  List<FeedbackItem> items)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CostsSummary() when $default != null:
return $default(_that.totalCents,_that.items);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int totalCents,  List<FeedbackItem> items)  $default,) {final _that = this;
switch (_that) {
case _CostsSummary():
return $default(_that.totalCents,_that.items);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int totalCents,  List<FeedbackItem> items)?  $default,) {final _that = this;
switch (_that) {
case _CostsSummary() when $default != null:
return $default(_that.totalCents,_that.items);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CostsSummary implements CostsSummary {
  const _CostsSummary({required this.totalCents,  List<FeedbackItem> items = const <FeedbackItem>[]}): _items = items;
  factory _CostsSummary.fromJson(Map<String, dynamic> json) => _$CostsSummaryFromJson(json);

@override final  int totalCents;
 final  List<FeedbackItem> _items;
@override@JsonKey() List<FeedbackItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}


/// Create a copy of CostsSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CostsSummaryCopyWith<_CostsSummary> get copyWith => __$CostsSummaryCopyWithImpl<_CostsSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CostsSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CostsSummary&&(identical(other.totalCents, totalCents) || other.totalCents == totalCents)&&const DeepCollectionEquality().equals(other.items, _items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,totalCents,const DeepCollectionEquality().hash(_items));
}

@override
String toString() {
    return 'CostsSummary(totalCents: $totalCents, items: $items)';
}


}

/// @nodoc
abstract mixin class _$CostsSummaryCopyWith<$Res> implements $CostsSummaryCopyWith<$Res> {
  factory _$CostsSummaryCopyWith(_CostsSummary value, $Res Function(_CostsSummary) _then) = __$CostsSummaryCopyWithImpl;
@override @useResult
$Res call({
 int totalCents, List<FeedbackItem> items
});




}
/// @nodoc
class __$CostsSummaryCopyWithImpl<$Res>
    implements _$CostsSummaryCopyWith<$Res> {
  __$CostsSummaryCopyWithImpl(this._self, this._then);

  final _CostsSummary _self;
  final $Res Function(_CostsSummary) _then;

/// Create a copy of CostsSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? totalCents = null,Object? items = null,}) {
  return _then(_CostsSummary(
totalCents: null == totalCents ? _self.totalCents : totalCents // ignore: cast_nullable_to_non_nullable
as int,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<FeedbackItem>,
  ));
}


}


/// @nodoc
mixin _$Tip {

/// The product's name, for example "☕️ Coffee Tip".
 String get name; int get amountCents; DateTime get createdAt;
/// Create a copy of Tip
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TipCopyWith<Tip> get copyWith => _$TipCopyWithImpl<Tip>(this as Tip, _$identity);

  /// Serializes this Tip to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Tip;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Tip&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.amountCents, _this.amountCents) || other.amountCents == _this.amountCents)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Tip;
  return Object.hash(runtimeType,_this.name,_this.amountCents,_this.createdAt);
}

@override
String toString() {
  final _this = this as Tip;
  return 'Tip(name: ${_this.name}, amountCents: ${_this.amountCents}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $TipCopyWith<$Res>  {
  factory $TipCopyWith(Tip value, $Res Function(Tip) _then) = _$TipCopyWithImpl;
@useResult
$Res call({
 String name, int amountCents, DateTime createdAt
});




}
/// @nodoc
class _$TipCopyWithImpl<$Res>
    implements $TipCopyWith<$Res> {
  _$TipCopyWithImpl(this._self, this._then);

  final Tip _self;
  final $Res Function(Tip) _then;

/// Create a copy of Tip
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? amountCents = null,Object? createdAt = null,}) {
  return _then(Tip(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [Tip].
extension TipPatterns on Tip {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Tip value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Tip() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Tip value)  $default,){
final _that = this;
switch (_that) {
case _Tip():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Tip value)?  $default,){
final _that = this;
switch (_that) {
case _Tip() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  int amountCents,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Tip() when $default != null:
return $default(_that.name,_that.amountCents,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  int amountCents,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _Tip():
return $default(_that.name,_that.amountCents,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  int amountCents,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _Tip() when $default != null:
return $default(_that.name,_that.amountCents,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Tip implements Tip {
  const _Tip({required this.name, required this.amountCents, required this.createdAt});
  factory _Tip.fromJson(Map<String, dynamic> json) => _$TipFromJson(json);

/// The product's name, for example "☕️ Coffee Tip".
@override final  String name;
@override final  int amountCents;
@override final  DateTime createdAt;

/// Create a copy of Tip
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TipCopyWith<_Tip> get copyWith => __$TipCopyWithImpl<_Tip>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TipToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Tip&&(identical(other.name, name) || other.name == name)&&(identical(other.amountCents, amountCents) || other.amountCents == amountCents)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,amountCents,createdAt);
}

@override
String toString() {
    return 'Tip(name: $name, amountCents: $amountCents, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$TipCopyWith<$Res> implements $TipCopyWith<$Res> {
  factory _$TipCopyWith(_Tip value, $Res Function(_Tip) _then) = __$TipCopyWithImpl;
@override @useResult
$Res call({
 String name, int amountCents, DateTime createdAt
});




}
/// @nodoc
class __$TipCopyWithImpl<$Res>
    implements _$TipCopyWith<$Res> {
  __$TipCopyWithImpl(this._self, this._then);

  final _Tip _self;
  final $Res Function(_Tip) _then;

/// Create a copy of Tip
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? amountCents = null,Object? createdAt = null,}) {
  return _then(_Tip(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$TipsSummary {

 int get totalCents; List<Tip> get items;/// When the backend last read Stripe for this app.
 DateTime? get checkedAt;/// Only on a pull-to-refresh answer; never saved.
@JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue) TipsRefresh? get refresh;
/// Create a copy of TipsSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TipsSummaryCopyWith<TipsSummary> get copyWith => _$TipsSummaryCopyWithImpl<TipsSummary>(this as TipsSummary, _$identity);

  /// Serializes this TipsSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TipsSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TipsSummary&&(identical(other.totalCents, _this.totalCents) || other.totalCents == _this.totalCents)&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.checkedAt, _this.checkedAt) || other.checkedAt == _this.checkedAt)&&(identical(other.refresh, _this.refresh) || other.refresh == _this.refresh));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TipsSummary;
  return Object.hash(runtimeType,_this.totalCents,const DeepCollectionEquality().hash(_this.items),_this.checkedAt,_this.refresh);
}

@override
String toString() {
  final _this = this as TipsSummary;
  return 'TipsSummary(totalCents: ${_this.totalCents}, items: ${_this.items}, checkedAt: ${_this.checkedAt}, refresh: ${_this.refresh})';
}


}

/// @nodoc
abstract mixin class $TipsSummaryCopyWith<$Res>  {
  factory $TipsSummaryCopyWith(TipsSummary value, $Res Function(TipsSummary) _then) = _$TipsSummaryCopyWithImpl;
@useResult
$Res call({
 int totalCents, List<Tip> items, DateTime? checkedAt,@JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue) TipsRefresh? refresh
});




}
/// @nodoc
class _$TipsSummaryCopyWithImpl<$Res>
    implements $TipsSummaryCopyWith<$Res> {
  _$TipsSummaryCopyWithImpl(this._self, this._then);

  final TipsSummary _self;
  final $Res Function(TipsSummary) _then;

/// Create a copy of TipsSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? totalCents = null,Object? items = null,Object? checkedAt = freezed,Object? refresh = freezed,}) {
  return _then(TipsSummary(
totalCents: null == totalCents ? _self.totalCents : totalCents // ignore: cast_nullable_to_non_nullable
as int,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<Tip>,checkedAt: freezed == checkedAt ? _self.checkedAt : checkedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,refresh: freezed == refresh ? _self.refresh : refresh // ignore: cast_nullable_to_non_nullable
as TipsRefresh?,
  ));
}

}


/// Adds pattern-matching-related methods to [TipsSummary].
extension TipsSummaryPatterns on TipsSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TipsSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TipsSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TipsSummary value)  $default,){
final _that = this;
switch (_that) {
case _TipsSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TipsSummary value)?  $default,){
final _that = this;
switch (_that) {
case _TipsSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int totalCents,  List<Tip> items,  DateTime? checkedAt, @JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  TipsRefresh? refresh)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TipsSummary() when $default != null:
return $default(_that.totalCents,_that.items,_that.checkedAt,_that.refresh);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int totalCents,  List<Tip> items,  DateTime? checkedAt, @JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  TipsRefresh? refresh)  $default,) {final _that = this;
switch (_that) {
case _TipsSummary():
return $default(_that.totalCents,_that.items,_that.checkedAt,_that.refresh);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int totalCents,  List<Tip> items,  DateTime? checkedAt, @JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  TipsRefresh? refresh)?  $default,) {final _that = this;
switch (_that) {
case _TipsSummary() when $default != null:
return $default(_that.totalCents,_that.items,_that.checkedAt,_that.refresh);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TipsSummary implements TipsSummary {
  const _TipsSummary({required this.totalCents,  List<Tip> items = const <Tip>[], this.checkedAt, @JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.refresh}): _items = items;
  factory _TipsSummary.fromJson(Map<String, dynamic> json) => _$TipsSummaryFromJson(json);

@override final  int totalCents;
 final  List<Tip> _items;
@override@JsonKey() List<Tip> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

/// When the backend last read Stripe for this app.
@override final  DateTime? checkedAt;
/// Only on a pull-to-refresh answer; never saved.
@override@JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  TipsRefresh? refresh;

/// Create a copy of TipsSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TipsSummaryCopyWith<_TipsSummary> get copyWith => __$TipsSummaryCopyWithImpl<_TipsSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TipsSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TipsSummary&&(identical(other.totalCents, totalCents) || other.totalCents == totalCents)&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.checkedAt, checkedAt) || other.checkedAt == checkedAt)&&(identical(other.refresh, refresh) || other.refresh == refresh));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,totalCents,const DeepCollectionEquality().hash(_items),checkedAt,refresh);
}

@override
String toString() {
    return 'TipsSummary(totalCents: $totalCents, items: $items, checkedAt: $checkedAt, refresh: $refresh)';
}


}

/// @nodoc
abstract mixin class _$TipsSummaryCopyWith<$Res> implements $TipsSummaryCopyWith<$Res> {
  factory _$TipsSummaryCopyWith(_TipsSummary value, $Res Function(_TipsSummary) _then) = __$TipsSummaryCopyWithImpl;
@override @useResult
$Res call({
 int totalCents, List<Tip> items, DateTime? checkedAt,@JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue) TipsRefresh? refresh
});




}
/// @nodoc
class __$TipsSummaryCopyWithImpl<$Res>
    implements _$TipsSummaryCopyWith<$Res> {
  __$TipsSummaryCopyWithImpl(this._self, this._then);

  final _TipsSummary _self;
  final $Res Function(_TipsSummary) _then;

/// Create a copy of TipsSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? totalCents = null,Object? items = null,Object? checkedAt = freezed,Object? refresh = freezed,}) {
  return _then(_TipsSummary(
totalCents: null == totalCents ? _self.totalCents : totalCents // ignore: cast_nullable_to_non_nullable
as int,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<Tip>,checkedAt: freezed == checkedAt ? _self.checkedAt : checkedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,refresh: freezed == refresh ? _self.refresh : refresh // ignore: cast_nullable_to_non_nullable
as TipsRefresh?,
  ));
}


}

// dart format on
