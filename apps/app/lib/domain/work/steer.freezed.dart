// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'steer.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Steering {

@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? get signal;/// What about the fic "more" or "less" is meant for; empty: all of it.
 List<String> get aspects;
/// Create a copy of Steering
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SteeringCopyWith<Steering> get copyWith => _$SteeringCopyWithImpl<Steering>(this as Steering, _$identity);

  /// Serializes this Steering to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Steering;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Steering&&(identical(other.signal, _this.signal) || other.signal == _this.signal)&&const DeepCollectionEquality().equals(other.aspects, _this.aspects));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Steering;
  return Object.hash(runtimeType,_this.signal,const DeepCollectionEquality().hash(_this.aspects));
}

@override
String toString() {
  final _this = this as Steering;
  return 'Steering(signal: ${_this.signal}, aspects: ${_this.aspects})';
}


}

/// @nodoc
abstract mixin class $SteeringCopyWith<$Res>  {
  factory $SteeringCopyWith(Steering value, $Res Function(Steering) _then) = _$SteeringCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? signal, List<String> aspects
});




}
/// @nodoc
class _$SteeringCopyWithImpl<$Res>
    implements $SteeringCopyWith<$Res> {
  _$SteeringCopyWithImpl(this._self, this._then);

  final Steering _self;
  final $Res Function(Steering) _then;

/// Create a copy of Steering
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? signal = freezed,Object? aspects = null,}) {
  return _then(Steering(
signal: freezed == signal ? _self.signal : signal // ignore: cast_nullable_to_non_nullable
as Steer?,aspects: null == aspects ? _self.aspects : aspects // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [Steering].
extension SteeringPatterns on Steering {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Steering value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Steering() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Steering value)  $default,){
final _that = this;
switch (_that) {
case _Steering():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Steering value)?  $default,){
final _that = this;
switch (_that) {
case _Steering() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Steer? signal,  List<String> aspects)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Steering() when $default != null:
return $default(_that.signal,_that.aspects);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Steer? signal,  List<String> aspects)  $default,) {final _that = this;
switch (_that) {
case _Steering():
return $default(_that.signal,_that.aspects);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Steer? signal,  List<String> aspects)?  $default,) {final _that = this;
switch (_that) {
case _Steering() when $default != null:
return $default(_that.signal,_that.aspects);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Steering implements Steering {
  const _Steering({@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.signal,  List<String> aspects = const <String>[]}): _aspects = aspects;
  factory _Steering.fromJson(Map<String, dynamic> json) => _$SteeringFromJson(json);

@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  Steer? signal;
/// What about the fic "more" or "less" is meant for; empty: all of it.
 final  List<String> _aspects;
/// What about the fic "more" or "less" is meant for; empty: all of it.
@override@JsonKey() List<String> get aspects {
  if (_aspects is EqualUnmodifiableListView) return _aspects;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_aspects);
}


/// Create a copy of Steering
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SteeringCopyWith<_Steering> get copyWith => __$SteeringCopyWithImpl<_Steering>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SteeringToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Steering&&(identical(other.signal, signal) || other.signal == signal)&&const DeepCollectionEquality().equals(other.aspects, _aspects));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,signal,const DeepCollectionEquality().hash(_aspects));
}

@override
String toString() {
    return 'Steering(signal: $signal, aspects: $aspects)';
}


}

/// @nodoc
abstract mixin class _$SteeringCopyWith<$Res> implements $SteeringCopyWith<$Res> {
  factory _$SteeringCopyWith(_Steering value, $Res Function(_Steering) _then) = __$SteeringCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? signal, List<String> aspects
});




}
/// @nodoc
class __$SteeringCopyWithImpl<$Res>
    implements _$SteeringCopyWith<$Res> {
  __$SteeringCopyWithImpl(this._self, this._then);

  final _Steering _self;
  final $Res Function(_Steering) _then;

/// Create a copy of Steering
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? signal = freezed,Object? aspects = null,}) {
  return _then(_Steering(
signal: freezed == signal ? _self.signal : signal // ignore: cast_nullable_to_non_nullable
as Steer?,aspects: null == aspects ? _self._aspects : aspects // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
