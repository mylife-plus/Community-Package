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

 int get totalCents;/// The currency of every amount here, the backend's one currency.
 String get currency; List<FeedbackItem> get items;/// Costs that belong to no feedback.
 List<ManualCost> get manual;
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
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CostsSummary&&(identical(other.totalCents, _this.totalCents) || other.totalCents == _this.totalCents)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&const DeepCollectionEquality().equals(other.items, _this.items)&&const DeepCollectionEquality().equals(other.manual, _this.manual));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CostsSummary;
  return Object.hash(runtimeType,_this.totalCents,_this.currency,const DeepCollectionEquality().hash(_this.items),const DeepCollectionEquality().hash(_this.manual));
}

@override
String toString() {
  final _this = this as CostsSummary;
  return 'CostsSummary(totalCents: ${_this.totalCents}, currency: ${_this.currency}, items: ${_this.items}, manual: ${_this.manual})';
}


}

/// @nodoc
abstract mixin class $CostsSummaryCopyWith<$Res>  {
  factory $CostsSummaryCopyWith(CostsSummary value, $Res Function(CostsSummary) _then) = _$CostsSummaryCopyWithImpl;
@useResult
$Res call({
 int totalCents, String currency, List<FeedbackItem> items, List<ManualCost> manual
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
@pragma('vm:prefer-inline') @override $Res call({Object? totalCents = null,Object? currency = null,Object? items = null,Object? manual = null,}) {
  return _then(CostsSummary(
totalCents: null == totalCents ? _self.totalCents : totalCents // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<FeedbackItem>,manual: null == manual ? _self.manual : manual // ignore: cast_nullable_to_non_nullable
as List<ManualCost>,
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int totalCents,  String currency,  List<FeedbackItem> items,  List<ManualCost> manual)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CostsSummary() when $default != null:
return $default(_that.totalCents,_that.currency,_that.items,_that.manual);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int totalCents,  String currency,  List<FeedbackItem> items,  List<ManualCost> manual)  $default,) {final _that = this;
switch (_that) {
case _CostsSummary():
return $default(_that.totalCents,_that.currency,_that.items,_that.manual);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int totalCents,  String currency,  List<FeedbackItem> items,  List<ManualCost> manual)?  $default,) {final _that = this;
switch (_that) {
case _CostsSummary() when $default != null:
return $default(_that.totalCents,_that.currency,_that.items,_that.manual);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CostsSummary extends CostsSummary {
  const _CostsSummary({required this.totalCents, this.currency = defaultCurrency,  List<FeedbackItem> items = const <FeedbackItem>[],  List<ManualCost> manual = const <ManualCost>[]}): _items = items,_manual = manual,super._();
  factory _CostsSummary.fromJson(Map<String, dynamic> json) => _$CostsSummaryFromJson(json);

@override final  int totalCents;
/// The currency of every amount here, the backend's one currency.
@override@JsonKey() final  String currency;
 final  List<FeedbackItem> _items;
@override@JsonKey() List<FeedbackItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

/// Costs that belong to no feedback.
 final  List<ManualCost> _manual;
/// Costs that belong to no feedback.
@override@JsonKey() List<ManualCost> get manual {
  if (_manual is EqualUnmodifiableListView) return _manual;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_manual);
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
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CostsSummary&&(identical(other.totalCents, totalCents) || other.totalCents == totalCents)&&(identical(other.currency, currency) || other.currency == currency)&&const DeepCollectionEquality().equals(other.items, _items)&&const DeepCollectionEquality().equals(other.manual, _manual));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,totalCents,currency,const DeepCollectionEquality().hash(_items),const DeepCollectionEquality().hash(_manual));
}

@override
String toString() {
    return 'CostsSummary(totalCents: $totalCents, currency: $currency, items: $items, manual: $manual)';
}


}

/// @nodoc
abstract mixin class _$CostsSummaryCopyWith<$Res> implements $CostsSummaryCopyWith<$Res> {
  factory _$CostsSummaryCopyWith(_CostsSummary value, $Res Function(_CostsSummary) _then) = __$CostsSummaryCopyWithImpl;
@override @useResult
$Res call({
 int totalCents, String currency, List<FeedbackItem> items, List<ManualCost> manual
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
@override @pragma('vm:prefer-inline') $Res call({Object? totalCents = null,Object? currency = null,Object? items = null,Object? manual = null,}) {
  return _then(_CostsSummary(
totalCents: null == totalCents ? _self.totalCents : totalCents // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<FeedbackItem>,manual: null == manual ? _self._manual : manual // ignore: cast_nullable_to_non_nullable
as List<ManualCost>,
  ));
}


}


/// @nodoc
mixin _$CostCategory {

 int get id; String? get emoji; String get name;
/// Create a copy of CostCategory
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CostCategoryCopyWith<CostCategory> get copyWith => _$CostCategoryCopyWithImpl<CostCategory>(this as CostCategory, _$identity);

  /// Serializes this CostCategory to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CostCategory;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CostCategory&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.emoji, _this.emoji) || other.emoji == _this.emoji)&&(identical(other.name, _this.name) || other.name == _this.name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CostCategory;
  return Object.hash(runtimeType,_this.id,_this.emoji,_this.name);
}

@override
String toString() {
  final _this = this as CostCategory;
  return 'CostCategory(id: ${_this.id}, emoji: ${_this.emoji}, name: ${_this.name})';
}


}

/// @nodoc
abstract mixin class $CostCategoryCopyWith<$Res>  {
  factory $CostCategoryCopyWith(CostCategory value, $Res Function(CostCategory) _then) = _$CostCategoryCopyWithImpl;
@useResult
$Res call({
 int id, String? emoji, String name
});




}
/// @nodoc
class _$CostCategoryCopyWithImpl<$Res>
    implements $CostCategoryCopyWith<$Res> {
  _$CostCategoryCopyWithImpl(this._self, this._then);

  final CostCategory _self;
  final $Res Function(CostCategory) _then;

/// Create a copy of CostCategory
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? emoji = freezed,Object? name = null,}) {
  return _then(CostCategory(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,emoji: freezed == emoji ? _self.emoji : emoji // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [CostCategory].
extension CostCategoryPatterns on CostCategory {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CostCategory value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CostCategory() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CostCategory value)  $default,){
final _that = this;
switch (_that) {
case _CostCategory():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CostCategory value)?  $default,){
final _that = this;
switch (_that) {
case _CostCategory() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String? emoji,  String name)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CostCategory() when $default != null:
return $default(_that.id,_that.emoji,_that.name);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String? emoji,  String name)  $default,) {final _that = this;
switch (_that) {
case _CostCategory():
return $default(_that.id,_that.emoji,_that.name);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String? emoji,  String name)?  $default,) {final _that = this;
switch (_that) {
case _CostCategory() when $default != null:
return $default(_that.id,_that.emoji,_that.name);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CostCategory implements CostCategory {
  const _CostCategory({required this.id, this.emoji, required this.name});
  factory _CostCategory.fromJson(Map<String, dynamic> json) => _$CostCategoryFromJson(json);

@override final  int id;
@override final  String? emoji;
@override final  String name;

/// Create a copy of CostCategory
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CostCategoryCopyWith<_CostCategory> get copyWith => __$CostCategoryCopyWithImpl<_CostCategory>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CostCategoryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CostCategory&&(identical(other.id, id) || other.id == id)&&(identical(other.emoji, emoji) || other.emoji == emoji)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,emoji,name);
}

@override
String toString() {
    return 'CostCategory(id: $id, emoji: $emoji, name: $name)';
}


}

/// @nodoc
abstract mixin class _$CostCategoryCopyWith<$Res> implements $CostCategoryCopyWith<$Res> {
  factory _$CostCategoryCopyWith(_CostCategory value, $Res Function(_CostCategory) _then) = __$CostCategoryCopyWithImpl;
@override @useResult
$Res call({
 int id, String? emoji, String name
});




}
/// @nodoc
class __$CostCategoryCopyWithImpl<$Res>
    implements _$CostCategoryCopyWith<$Res> {
  __$CostCategoryCopyWithImpl(this._self, this._then);

  final _CostCategory _self;
  final $Res Function(_CostCategory) _then;

/// Create a copy of CostCategory
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? emoji = freezed,Object? name = null,}) {
  return _then(_CostCategory(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,emoji: freezed == emoji ? _self.emoji : emoji // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$ManualCost {

 int get id;/// The calendar day, `YYYY-MM-DD`.
 String get date; String get description; int get amountCents; CostCategory get category;
/// Create a copy of ManualCost
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ManualCostCopyWith<ManualCost> get copyWith => _$ManualCostCopyWithImpl<ManualCost>(this as ManualCost, _$identity);

  /// Serializes this ManualCost to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ManualCost;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ManualCost&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.date, _this.date) || other.date == _this.date)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.amountCents, _this.amountCents) || other.amountCents == _this.amountCents)&&(identical(other.category, _this.category) || other.category == _this.category));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ManualCost;
  return Object.hash(runtimeType,_this.id,_this.date,_this.description,_this.amountCents,_this.category);
}

@override
String toString() {
  final _this = this as ManualCost;
  return 'ManualCost(id: ${_this.id}, date: ${_this.date}, description: ${_this.description}, amountCents: ${_this.amountCents}, category: ${_this.category})';
}


}

/// @nodoc
abstract mixin class $ManualCostCopyWith<$Res>  {
  factory $ManualCostCopyWith(ManualCost value, $Res Function(ManualCost) _then) = _$ManualCostCopyWithImpl;
@useResult
$Res call({
 int id, String date, String description, int amountCents, CostCategory category
});


$CostCategoryCopyWith<$Res> get category;

}
/// @nodoc
class _$ManualCostCopyWithImpl<$Res>
    implements $ManualCostCopyWith<$Res> {
  _$ManualCostCopyWithImpl(this._self, this._then);

  final ManualCost _self;
  final $Res Function(ManualCost) _then;

/// Create a copy of ManualCost
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? date = null,Object? description = null,Object? amountCents = null,Object? category = null,}) {
  return _then(ManualCost(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as CostCategory,
  ));
}
/// Create a copy of ManualCost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CostCategoryCopyWith<$Res> get category {
  
  return $CostCategoryCopyWith<$Res>(_self.category, (value) {
    return _then(_self.copyWith(category: value));
  });
}
}


/// Adds pattern-matching-related methods to [ManualCost].
extension ManualCostPatterns on ManualCost {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ManualCost value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ManualCost() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ManualCost value)  $default,){
final _that = this;
switch (_that) {
case _ManualCost():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ManualCost value)?  $default,){
final _that = this;
switch (_that) {
case _ManualCost() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String date,  String description,  int amountCents,  CostCategory category)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ManualCost() when $default != null:
return $default(_that.id,_that.date,_that.description,_that.amountCents,_that.category);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String date,  String description,  int amountCents,  CostCategory category)  $default,) {final _that = this;
switch (_that) {
case _ManualCost():
return $default(_that.id,_that.date,_that.description,_that.amountCents,_that.category);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String date,  String description,  int amountCents,  CostCategory category)?  $default,) {final _that = this;
switch (_that) {
case _ManualCost() when $default != null:
return $default(_that.id,_that.date,_that.description,_that.amountCents,_that.category);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ManualCost extends ManualCost {
  const _ManualCost({required this.id, required this.date, required this.description, required this.amountCents, required this.category}): super._();
  factory _ManualCost.fromJson(Map<String, dynamic> json) => _$ManualCostFromJson(json);

@override final  int id;
/// The calendar day, `YYYY-MM-DD`.
@override final  String date;
@override final  String description;
@override final  int amountCents;
@override final  CostCategory category;

/// Create a copy of ManualCost
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ManualCostCopyWith<_ManualCost> get copyWith => __$ManualCostCopyWithImpl<_ManualCost>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ManualCostToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ManualCost&&(identical(other.id, id) || other.id == id)&&(identical(other.date, date) || other.date == date)&&(identical(other.description, description) || other.description == description)&&(identical(other.amountCents, amountCents) || other.amountCents == amountCents)&&(identical(other.category, category) || other.category == category));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,date,description,amountCents,category);
}

@override
String toString() {
    return 'ManualCost(id: $id, date: $date, description: $description, amountCents: $amountCents, category: $category)';
}


}

/// @nodoc
abstract mixin class _$ManualCostCopyWith<$Res> implements $ManualCostCopyWith<$Res> {
  factory _$ManualCostCopyWith(_ManualCost value, $Res Function(_ManualCost) _then) = __$ManualCostCopyWithImpl;
@override @useResult
$Res call({
 int id, String date, String description, int amountCents, CostCategory category
});


@override $CostCategoryCopyWith<$Res> get category;

}
/// @nodoc
class __$ManualCostCopyWithImpl<$Res>
    implements _$ManualCostCopyWith<$Res> {
  __$ManualCostCopyWithImpl(this._self, this._then);

  final _ManualCost _self;
  final $Res Function(_ManualCost) _then;

/// Create a copy of ManualCost
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? date = null,Object? description = null,Object? amountCents = null,Object? category = null,}) {
  return _then(_ManualCost(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as CostCategory,
  ));
}

/// Create a copy of ManualCost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CostCategoryCopyWith<$Res> get category {
  
  return $CostCategoryCopyWith<$Res>(_self.category, (value) {
    return _then(_self.copyWith(category: value));
  });
}
}


/// @nodoc
mixin _$Tip {

/// The product's name, for example "☕️ Coffee Tip", or the manual
/// tip's emoji and title.
 String get name; int get amountCents; DateTime get createdAt;/// Only on manual tips, which the admin can delete by it.
 int? get id; bool get manual;/// A manual tip's calendar day, `YYYY-MM-DD`.
 String? get date;/// A manual tip's emoji and title, which [name] joins.
 String? get emoji; String? get title;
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
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Tip&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.amountCents, _this.amountCents) || other.amountCents == _this.amountCents)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.manual, _this.manual) || other.manual == _this.manual)&&(identical(other.date, _this.date) || other.date == _this.date)&&(identical(other.emoji, _this.emoji) || other.emoji == _this.emoji)&&(identical(other.title, _this.title) || other.title == _this.title));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Tip;
  return Object.hash(runtimeType,_this.name,_this.amountCents,_this.createdAt,_this.id,_this.manual,_this.date,_this.emoji,_this.title);
}

@override
String toString() {
  final _this = this as Tip;
  return 'Tip(name: ${_this.name}, amountCents: ${_this.amountCents}, createdAt: ${_this.createdAt}, id: ${_this.id}, manual: ${_this.manual}, date: ${_this.date}, emoji: ${_this.emoji}, title: ${_this.title})';
}


}

/// @nodoc
abstract mixin class $TipCopyWith<$Res>  {
  factory $TipCopyWith(Tip value, $Res Function(Tip) _then) = _$TipCopyWithImpl;
@useResult
$Res call({
 String name, int amountCents, DateTime createdAt, int? id, bool manual, String? date, String? emoji, String? title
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
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? amountCents = null,Object? createdAt = null,Object? id = freezed,Object? manual = null,Object? date = freezed,Object? emoji = freezed,Object? title = freezed,}) {
  return _then(Tip(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,manual: null == manual ? _self.manual : manual // ignore: cast_nullable_to_non_nullable
as bool,date: freezed == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String?,emoji: freezed == emoji ? _self.emoji : emoji // ignore: cast_nullable_to_non_nullable
as String?,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  int amountCents,  DateTime createdAt,  int? id,  bool manual,  String? date,  String? emoji,  String? title)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Tip() when $default != null:
return $default(_that.name,_that.amountCents,_that.createdAt,_that.id,_that.manual,_that.date,_that.emoji,_that.title);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  int amountCents,  DateTime createdAt,  int? id,  bool manual,  String? date,  String? emoji,  String? title)  $default,) {final _that = this;
switch (_that) {
case _Tip():
return $default(_that.name,_that.amountCents,_that.createdAt,_that.id,_that.manual,_that.date,_that.emoji,_that.title);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  int amountCents,  DateTime createdAt,  int? id,  bool manual,  String? date,  String? emoji,  String? title)?  $default,) {final _that = this;
switch (_that) {
case _Tip() when $default != null:
return $default(_that.name,_that.amountCents,_that.createdAt,_that.id,_that.manual,_that.date,_that.emoji,_that.title);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Tip extends Tip {
  const _Tip({required this.name, required this.amountCents, required this.createdAt, this.id, this.manual = false, this.date, this.emoji, this.title}): super._();
  factory _Tip.fromJson(Map<String, dynamic> json) => _$TipFromJson(json);

/// The product's name, for example "☕️ Coffee Tip", or the manual
/// tip's emoji and title.
@override final  String name;
@override final  int amountCents;
@override final  DateTime createdAt;
/// Only on manual tips, which the admin can delete by it.
@override final  int? id;
@override@JsonKey() final  bool manual;
/// A manual tip's calendar day, `YYYY-MM-DD`.
@override final  String? date;
/// A manual tip's emoji and title, which [name] joins.
@override final  String? emoji;
@override final  String? title;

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
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Tip&&(identical(other.name, name) || other.name == name)&&(identical(other.amountCents, amountCents) || other.amountCents == amountCents)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.id, id) || other.id == id)&&(identical(other.manual, manual) || other.manual == manual)&&(identical(other.date, date) || other.date == date)&&(identical(other.emoji, emoji) || other.emoji == emoji)&&(identical(other.title, title) || other.title == title));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,amountCents,createdAt,id,manual,date,emoji,title);
}

@override
String toString() {
    return 'Tip(name: $name, amountCents: $amountCents, createdAt: $createdAt, id: $id, manual: $manual, date: $date, emoji: $emoji, title: $title)';
}


}

/// @nodoc
abstract mixin class _$TipCopyWith<$Res> implements $TipCopyWith<$Res> {
  factory _$TipCopyWith(_Tip value, $Res Function(_Tip) _then) = __$TipCopyWithImpl;
@override @useResult
$Res call({
 String name, int amountCents, DateTime createdAt, int? id, bool manual, String? date, String? emoji, String? title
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
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? amountCents = null,Object? createdAt = null,Object? id = freezed,Object? manual = null,Object? date = freezed,Object? emoji = freezed,Object? title = freezed,}) {
  return _then(_Tip(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,manual: null == manual ? _self.manual : manual // ignore: cast_nullable_to_non_nullable
as bool,date: freezed == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String?,emoji: freezed == emoji ? _self.emoji : emoji // ignore: cast_nullable_to_non_nullable
as String?,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$TipsSummary {

 int get totalCents;/// The currency of every amount here, the backend's one currency.
 String get currency; List<Tip> get items;/// When the backend last read Stripe for this app.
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
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TipsSummary&&(identical(other.totalCents, _this.totalCents) || other.totalCents == _this.totalCents)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.checkedAt, _this.checkedAt) || other.checkedAt == _this.checkedAt)&&(identical(other.refresh, _this.refresh) || other.refresh == _this.refresh));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TipsSummary;
  return Object.hash(runtimeType,_this.totalCents,_this.currency,const DeepCollectionEquality().hash(_this.items),_this.checkedAt,_this.refresh);
}

@override
String toString() {
  final _this = this as TipsSummary;
  return 'TipsSummary(totalCents: ${_this.totalCents}, currency: ${_this.currency}, items: ${_this.items}, checkedAt: ${_this.checkedAt}, refresh: ${_this.refresh})';
}


}

/// @nodoc
abstract mixin class $TipsSummaryCopyWith<$Res>  {
  factory $TipsSummaryCopyWith(TipsSummary value, $Res Function(TipsSummary) _then) = _$TipsSummaryCopyWithImpl;
@useResult
$Res call({
 int totalCents, String currency, List<Tip> items, DateTime? checkedAt,@JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue) TipsRefresh? refresh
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
@pragma('vm:prefer-inline') @override $Res call({Object? totalCents = null,Object? currency = null,Object? items = null,Object? checkedAt = freezed,Object? refresh = freezed,}) {
  return _then(TipsSummary(
totalCents: null == totalCents ? _self.totalCents : totalCents // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int totalCents,  String currency,  List<Tip> items,  DateTime? checkedAt, @JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  TipsRefresh? refresh)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TipsSummary() when $default != null:
return $default(_that.totalCents,_that.currency,_that.items,_that.checkedAt,_that.refresh);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int totalCents,  String currency,  List<Tip> items,  DateTime? checkedAt, @JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  TipsRefresh? refresh)  $default,) {final _that = this;
switch (_that) {
case _TipsSummary():
return $default(_that.totalCents,_that.currency,_that.items,_that.checkedAt,_that.refresh);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int totalCents,  String currency,  List<Tip> items,  DateTime? checkedAt, @JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  TipsRefresh? refresh)?  $default,) {final _that = this;
switch (_that) {
case _TipsSummary() when $default != null:
return $default(_that.totalCents,_that.currency,_that.items,_that.checkedAt,_that.refresh);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TipsSummary implements TipsSummary {
  const _TipsSummary({required this.totalCents, this.currency = defaultCurrency,  List<Tip> items = const <Tip>[], this.checkedAt, @JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.refresh}): _items = items;
  factory _TipsSummary.fromJson(Map<String, dynamic> json) => _$TipsSummaryFromJson(json);

@override final  int totalCents;
/// The currency of every amount here, the backend's one currency.
@override@JsonKey() final  String currency;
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
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TipsSummary&&(identical(other.totalCents, totalCents) || other.totalCents == totalCents)&&(identical(other.currency, currency) || other.currency == currency)&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.checkedAt, checkedAt) || other.checkedAt == checkedAt)&&(identical(other.refresh, refresh) || other.refresh == refresh));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,totalCents,currency,const DeepCollectionEquality().hash(_items),checkedAt,refresh);
}

@override
String toString() {
    return 'TipsSummary(totalCents: $totalCents, currency: $currency, items: $items, checkedAt: $checkedAt, refresh: $refresh)';
}


}

/// @nodoc
abstract mixin class _$TipsSummaryCopyWith<$Res> implements $TipsSummaryCopyWith<$Res> {
  factory _$TipsSummaryCopyWith(_TipsSummary value, $Res Function(_TipsSummary) _then) = __$TipsSummaryCopyWithImpl;
@override @useResult
$Res call({
 int totalCents, String currency, List<Tip> items, DateTime? checkedAt,@JsonKey(includeToJson: false, unknownEnumValue: JsonKey.nullForUndefinedEnumValue) TipsRefresh? refresh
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
@override @pragma('vm:prefer-inline') $Res call({Object? totalCents = null,Object? currency = null,Object? items = null,Object? checkedAt = freezed,Object? refresh = freezed,}) {
  return _then(_TipsSummary(
totalCents: null == totalCents ? _self.totalCents : totalCents // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<Tip>,checkedAt: freezed == checkedAt ? _self.checkedAt : checkedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,refresh: freezed == refresh ? _self.refresh : refresh // ignore: cast_nullable_to_non_nullable
as TipsRefresh?,
  ));
}


}

// dart format on
