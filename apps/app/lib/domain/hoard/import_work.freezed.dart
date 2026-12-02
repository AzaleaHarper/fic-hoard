// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'import_work.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ImportWork {

 WorkRef get work; Shelf? get status; int? get chapter; int? get rating; String? get note;/// What the place it comes from knew about the fic (the `WorkMeta`
/// shape of `packages/core`).
 Map<String, dynamic>? get meta;
/// Create a copy of ImportWork
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ImportWorkCopyWith<ImportWork> get copyWith => _$ImportWorkCopyWithImpl<ImportWork>(this as ImportWork, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ImportWork;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ImportWork&&(identical(other.work, _this.work) || other.work == _this.work)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.chapter, _this.chapter) || other.chapter == _this.chapter)&&(identical(other.rating, _this.rating) || other.rating == _this.rating)&&(identical(other.note, _this.note) || other.note == _this.note)&&const DeepCollectionEquality().equals(other.meta, _this.meta));
}


@override
int get hashCode {
  final _this = this as ImportWork;
  return Object.hash(runtimeType,_this.work,_this.status,_this.chapter,_this.rating,_this.note,const DeepCollectionEquality().hash(_this.meta));
}

@override
String toString() {
  final _this = this as ImportWork;
  return 'ImportWork(work: ${_this.work}, status: ${_this.status}, chapter: ${_this.chapter}, rating: ${_this.rating}, note: ${_this.note}, meta: ${_this.meta})';
}


}

/// @nodoc
abstract mixin class $ImportWorkCopyWith<$Res>  {
  factory $ImportWorkCopyWith(ImportWork value, $Res Function(ImportWork) _then) = _$ImportWorkCopyWithImpl;
@useResult
$Res call({
 WorkRef work, Shelf? status, int? chapter, int? rating, String? note, Map<String, dynamic>? meta
});


$WorkRefCopyWith<$Res> get work;

}
/// @nodoc
class _$ImportWorkCopyWithImpl<$Res>
    implements $ImportWorkCopyWith<$Res> {
  _$ImportWorkCopyWithImpl(this._self, this._then);

  final ImportWork _self;
  final $Res Function(ImportWork) _then;

/// Create a copy of ImportWork
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? work = null,Object? status = freezed,Object? chapter = freezed,Object? rating = freezed,Object? note = freezed,Object? meta = freezed,}) {
  return _then(ImportWork(
work: null == work ? _self.work : work // ignore: cast_nullable_to_non_nullable
as WorkRef,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as Shelf?,chapter: freezed == chapter ? _self.chapter : chapter // ignore: cast_nullable_to_non_nullable
as int?,rating: freezed == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as int?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,meta: freezed == meta ? _self.meta : meta // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}
/// Create a copy of ImportWork
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkRefCopyWith<$Res> get work {
  
  return $WorkRefCopyWith<$Res>(_self.work, (value) {
    return _then(_self.copyWith(work: value));
  });
}
}


/// Adds pattern-matching-related methods to [ImportWork].
extension ImportWorkPatterns on ImportWork {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ImportWork value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ImportWork() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ImportWork value)  $default,){
final _that = this;
switch (_that) {
case _ImportWork():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ImportWork value)?  $default,){
final _that = this;
switch (_that) {
case _ImportWork() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( WorkRef work,  Shelf? status,  int? chapter,  int? rating,  String? note,  Map<String, dynamic>? meta)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ImportWork() when $default != null:
return $default(_that.work,_that.status,_that.chapter,_that.rating,_that.note,_that.meta);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( WorkRef work,  Shelf? status,  int? chapter,  int? rating,  String? note,  Map<String, dynamic>? meta)  $default,) {final _that = this;
switch (_that) {
case _ImportWork():
return $default(_that.work,_that.status,_that.chapter,_that.rating,_that.note,_that.meta);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( WorkRef work,  Shelf? status,  int? chapter,  int? rating,  String? note,  Map<String, dynamic>? meta)?  $default,) {final _that = this;
switch (_that) {
case _ImportWork() when $default != null:
return $default(_that.work,_that.status,_that.chapter,_that.rating,_that.note,_that.meta);case _:
  return null;

}
}

}

/// @nodoc


class _ImportWork implements ImportWork {
  const _ImportWork({required this.work, this.status, this.chapter, this.rating, this.note,  Map<String, dynamic>? meta}): _meta = meta;
  

@override final  WorkRef work;
@override final  Shelf? status;
@override final  int? chapter;
@override final  int? rating;
@override final  String? note;
/// What the place it comes from knew about the fic (the `WorkMeta`
/// shape of `packages/core`).
 final  Map<String, dynamic>? _meta;
/// What the place it comes from knew about the fic (the `WorkMeta`
/// shape of `packages/core`).
@override Map<String, dynamic>? get meta {
  final value = _meta;
  if (value == null) return null;
  if (_meta is EqualUnmodifiableMapView) return _meta;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


/// Create a copy of ImportWork
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ImportWorkCopyWith<_ImportWork> get copyWith => __$ImportWorkCopyWithImpl<_ImportWork>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ImportWork&&(identical(other.work, work) || other.work == work)&&(identical(other.status, status) || other.status == status)&&(identical(other.chapter, chapter) || other.chapter == chapter)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.meta, _meta));
}


@override
int get hashCode {
    return Object.hash(runtimeType,work,status,chapter,rating,note,const DeepCollectionEquality().hash(_meta));
}

@override
String toString() {
    return 'ImportWork(work: $work, status: $status, chapter: $chapter, rating: $rating, note: $note, meta: $meta)';
}


}

/// @nodoc
abstract mixin class _$ImportWorkCopyWith<$Res> implements $ImportWorkCopyWith<$Res> {
  factory _$ImportWorkCopyWith(_ImportWork value, $Res Function(_ImportWork) _then) = __$ImportWorkCopyWithImpl;
@override @useResult
$Res call({
 WorkRef work, Shelf? status, int? chapter, int? rating, String? note, Map<String, dynamic>? meta
});


@override $WorkRefCopyWith<$Res> get work;

}
/// @nodoc
class __$ImportWorkCopyWithImpl<$Res>
    implements _$ImportWorkCopyWith<$Res> {
  __$ImportWorkCopyWithImpl(this._self, this._then);

  final _ImportWork _self;
  final $Res Function(_ImportWork) _then;

/// Create a copy of ImportWork
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? work = null,Object? status = freezed,Object? chapter = freezed,Object? rating = freezed,Object? note = freezed,Object? meta = freezed,}) {
  return _then(_ImportWork(
work: null == work ? _self.work : work // ignore: cast_nullable_to_non_nullable
as WorkRef,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as Shelf?,chapter: freezed == chapter ? _self.chapter : chapter // ignore: cast_nullable_to_non_nullable
as int?,rating: freezed == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as int?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,meta: freezed == meta ? _self._meta : meta // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}

/// Create a copy of ImportWork
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkRefCopyWith<$Res> get work {
  
  return $WorkRefCopyWith<$Res>(_self.work, (value) {
    return _then(_self.copyWith(work: value));
  });
}
}


/// @nodoc
mixin _$ImportPreview {

@JsonKey(name: 'new') List<String> get fresh; List<String> get have; int get unsupportedCount;/// The first fifty of them.
 List<String> get unsupported;
/// Create a copy of ImportPreview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ImportPreviewCopyWith<ImportPreview> get copyWith => _$ImportPreviewCopyWithImpl<ImportPreview>(this as ImportPreview, _$identity);

  /// Serializes this ImportPreview to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ImportPreview;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ImportPreview&&const DeepCollectionEquality().equals(other.fresh, _this.fresh)&&const DeepCollectionEquality().equals(other.have, _this.have)&&(identical(other.unsupportedCount, _this.unsupportedCount) || other.unsupportedCount == _this.unsupportedCount)&&const DeepCollectionEquality().equals(other.unsupported, _this.unsupported));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ImportPreview;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.fresh),const DeepCollectionEquality().hash(_this.have),_this.unsupportedCount,const DeepCollectionEquality().hash(_this.unsupported));
}

@override
String toString() {
  final _this = this as ImportPreview;
  return 'ImportPreview(fresh: ${_this.fresh}, have: ${_this.have}, unsupportedCount: ${_this.unsupportedCount}, unsupported: ${_this.unsupported})';
}


}

/// @nodoc
abstract mixin class $ImportPreviewCopyWith<$Res>  {
  factory $ImportPreviewCopyWith(ImportPreview value, $Res Function(ImportPreview) _then) = _$ImportPreviewCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'new') List<String> fresh, List<String> have, int unsupportedCount, List<String> unsupported
});




}
/// @nodoc
class _$ImportPreviewCopyWithImpl<$Res>
    implements $ImportPreviewCopyWith<$Res> {
  _$ImportPreviewCopyWithImpl(this._self, this._then);

  final ImportPreview _self;
  final $Res Function(ImportPreview) _then;

/// Create a copy of ImportPreview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fresh = null,Object? have = null,Object? unsupportedCount = null,Object? unsupported = null,}) {
  return _then(ImportPreview(
fresh: null == fresh ? _self.fresh : fresh // ignore: cast_nullable_to_non_nullable
as List<String>,have: null == have ? _self.have : have // ignore: cast_nullable_to_non_nullable
as List<String>,unsupportedCount: null == unsupportedCount ? _self.unsupportedCount : unsupportedCount // ignore: cast_nullable_to_non_nullable
as int,unsupported: null == unsupported ? _self.unsupported : unsupported // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [ImportPreview].
extension ImportPreviewPatterns on ImportPreview {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ImportPreview value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ImportPreview() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ImportPreview value)  $default,){
final _that = this;
switch (_that) {
case _ImportPreview():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ImportPreview value)?  $default,){
final _that = this;
switch (_that) {
case _ImportPreview() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'new')  List<String> fresh,  List<String> have,  int unsupportedCount,  List<String> unsupported)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ImportPreview() when $default != null:
return $default(_that.fresh,_that.have,_that.unsupportedCount,_that.unsupported);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'new')  List<String> fresh,  List<String> have,  int unsupportedCount,  List<String> unsupported)  $default,) {final _that = this;
switch (_that) {
case _ImportPreview():
return $default(_that.fresh,_that.have,_that.unsupportedCount,_that.unsupported);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'new')  List<String> fresh,  List<String> have,  int unsupportedCount,  List<String> unsupported)?  $default,) {final _that = this;
switch (_that) {
case _ImportPreview() when $default != null:
return $default(_that.fresh,_that.have,_that.unsupportedCount,_that.unsupported);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ImportPreview implements ImportPreview {
  const _ImportPreview({@JsonKey(name: 'new') required  List<String> fresh, required  List<String> have, required this.unsupportedCount, required  List<String> unsupported}): _fresh = fresh,_have = have,_unsupported = unsupported;
  factory _ImportPreview.fromJson(Map<String, dynamic> json) => _$ImportPreviewFromJson(json);

 final  List<String> _fresh;
@override@JsonKey(name: 'new') List<String> get fresh {
  if (_fresh is EqualUnmodifiableListView) return _fresh;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_fresh);
}

 final  List<String> _have;
@override List<String> get have {
  if (_have is EqualUnmodifiableListView) return _have;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_have);
}

@override final  int unsupportedCount;
/// The first fifty of them.
 final  List<String> _unsupported;
/// The first fifty of them.
@override List<String> get unsupported {
  if (_unsupported is EqualUnmodifiableListView) return _unsupported;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_unsupported);
}


/// Create a copy of ImportPreview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ImportPreviewCopyWith<_ImportPreview> get copyWith => __$ImportPreviewCopyWithImpl<_ImportPreview>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ImportPreviewToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ImportPreview&&const DeepCollectionEquality().equals(other.fresh, _fresh)&&const DeepCollectionEquality().equals(other.have, _have)&&(identical(other.unsupportedCount, unsupportedCount) || other.unsupportedCount == unsupportedCount)&&const DeepCollectionEquality().equals(other.unsupported, _unsupported));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_fresh),const DeepCollectionEquality().hash(_have),unsupportedCount,const DeepCollectionEquality().hash(_unsupported));
}

@override
String toString() {
    return 'ImportPreview(fresh: $fresh, have: $have, unsupportedCount: $unsupportedCount, unsupported: $unsupported)';
}


}

/// @nodoc
abstract mixin class _$ImportPreviewCopyWith<$Res> implements $ImportPreviewCopyWith<$Res> {
  factory _$ImportPreviewCopyWith(_ImportPreview value, $Res Function(_ImportPreview) _then) = __$ImportPreviewCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'new') List<String> fresh, List<String> have, int unsupportedCount, List<String> unsupported
});




}
/// @nodoc
class __$ImportPreviewCopyWithImpl<$Res>
    implements _$ImportPreviewCopyWith<$Res> {
  __$ImportPreviewCopyWithImpl(this._self, this._then);

  final _ImportPreview _self;
  final $Res Function(_ImportPreview) _then;

/// Create a copy of ImportPreview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fresh = null,Object? have = null,Object? unsupportedCount = null,Object? unsupported = null,}) {
  return _then(_ImportPreview(
fresh: null == fresh ? _self._fresh : fresh // ignore: cast_nullable_to_non_nullable
as List<String>,have: null == have ? _self._have : have // ignore: cast_nullable_to_non_nullable
as List<String>,unsupportedCount: null == unsupportedCount ? _self.unsupportedCount : unsupportedCount // ignore: cast_nullable_to_non_nullable
as int,unsupported: null == unsupported ? _self._unsupported : unsupported // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}


/// @nodoc
mixin _$ImportDone {

 int get added; int get already; int get unsupportedCount; List<String> get unsupported;
/// Create a copy of ImportDone
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ImportDoneCopyWith<ImportDone> get copyWith => _$ImportDoneCopyWithImpl<ImportDone>(this as ImportDone, _$identity);

  /// Serializes this ImportDone to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ImportDone;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ImportDone&&(identical(other.added, _this.added) || other.added == _this.added)&&(identical(other.already, _this.already) || other.already == _this.already)&&(identical(other.unsupportedCount, _this.unsupportedCount) || other.unsupportedCount == _this.unsupportedCount)&&const DeepCollectionEquality().equals(other.unsupported, _this.unsupported));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ImportDone;
  return Object.hash(runtimeType,_this.added,_this.already,_this.unsupportedCount,const DeepCollectionEquality().hash(_this.unsupported));
}

@override
String toString() {
  final _this = this as ImportDone;
  return 'ImportDone(added: ${_this.added}, already: ${_this.already}, unsupportedCount: ${_this.unsupportedCount}, unsupported: ${_this.unsupported})';
}


}

/// @nodoc
abstract mixin class $ImportDoneCopyWith<$Res>  {
  factory $ImportDoneCopyWith(ImportDone value, $Res Function(ImportDone) _then) = _$ImportDoneCopyWithImpl;
@useResult
$Res call({
 int added, int already, int unsupportedCount, List<String> unsupported
});




}
/// @nodoc
class _$ImportDoneCopyWithImpl<$Res>
    implements $ImportDoneCopyWith<$Res> {
  _$ImportDoneCopyWithImpl(this._self, this._then);

  final ImportDone _self;
  final $Res Function(ImportDone) _then;

/// Create a copy of ImportDone
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? added = null,Object? already = null,Object? unsupportedCount = null,Object? unsupported = null,}) {
  return _then(ImportDone(
added: null == added ? _self.added : added // ignore: cast_nullable_to_non_nullable
as int,already: null == already ? _self.already : already // ignore: cast_nullable_to_non_nullable
as int,unsupportedCount: null == unsupportedCount ? _self.unsupportedCount : unsupportedCount // ignore: cast_nullable_to_non_nullable
as int,unsupported: null == unsupported ? _self.unsupported : unsupported // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [ImportDone].
extension ImportDonePatterns on ImportDone {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ImportDone value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ImportDone() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ImportDone value)  $default,){
final _that = this;
switch (_that) {
case _ImportDone():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ImportDone value)?  $default,){
final _that = this;
switch (_that) {
case _ImportDone() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int added,  int already,  int unsupportedCount,  List<String> unsupported)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ImportDone() when $default != null:
return $default(_that.added,_that.already,_that.unsupportedCount,_that.unsupported);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int added,  int already,  int unsupportedCount,  List<String> unsupported)  $default,) {final _that = this;
switch (_that) {
case _ImportDone():
return $default(_that.added,_that.already,_that.unsupportedCount,_that.unsupported);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int added,  int already,  int unsupportedCount,  List<String> unsupported)?  $default,) {final _that = this;
switch (_that) {
case _ImportDone() when $default != null:
return $default(_that.added,_that.already,_that.unsupportedCount,_that.unsupported);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ImportDone implements ImportDone {
  const _ImportDone({required this.added, required this.already, required this.unsupportedCount, required  List<String> unsupported}): _unsupported = unsupported;
  factory _ImportDone.fromJson(Map<String, dynamic> json) => _$ImportDoneFromJson(json);

@override final  int added;
@override final  int already;
@override final  int unsupportedCount;
 final  List<String> _unsupported;
@override List<String> get unsupported {
  if (_unsupported is EqualUnmodifiableListView) return _unsupported;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_unsupported);
}


/// Create a copy of ImportDone
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ImportDoneCopyWith<_ImportDone> get copyWith => __$ImportDoneCopyWithImpl<_ImportDone>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ImportDoneToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ImportDone&&(identical(other.added, added) || other.added == added)&&(identical(other.already, already) || other.already == already)&&(identical(other.unsupportedCount, unsupportedCount) || other.unsupportedCount == unsupportedCount)&&const DeepCollectionEquality().equals(other.unsupported, _unsupported));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,added,already,unsupportedCount,const DeepCollectionEquality().hash(_unsupported));
}

@override
String toString() {
    return 'ImportDone(added: $added, already: $already, unsupportedCount: $unsupportedCount, unsupported: $unsupported)';
}


}

/// @nodoc
abstract mixin class _$ImportDoneCopyWith<$Res> implements $ImportDoneCopyWith<$Res> {
  factory _$ImportDoneCopyWith(_ImportDone value, $Res Function(_ImportDone) _then) = __$ImportDoneCopyWithImpl;
@override @useResult
$Res call({
 int added, int already, int unsupportedCount, List<String> unsupported
});




}
/// @nodoc
class __$ImportDoneCopyWithImpl<$Res>
    implements _$ImportDoneCopyWith<$Res> {
  __$ImportDoneCopyWithImpl(this._self, this._then);

  final _ImportDone _self;
  final $Res Function(_ImportDone) _then;

/// Create a copy of ImportDone
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? added = null,Object? already = null,Object? unsupportedCount = null,Object? unsupported = null,}) {
  return _then(_ImportDone(
added: null == added ? _self.added : added // ignore: cast_nullable_to_non_nullable
as int,already: null == already ? _self.already : already // ignore: cast_nullable_to_non_nullable
as int,unsupportedCount: null == unsupportedCount ? _self.unsupportedCount : unsupportedCount // ignore: cast_nullable_to_non_nullable
as int,unsupported: null == unsupported ? _self._unsupported : unsupported // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
