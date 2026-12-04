// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Place {

 int get chapter;/// How far through that chapter's text, 0 to 1.
 double get fraction; String get at;
/// Create a copy of Place
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlaceCopyWith<Place> get copyWith => _$PlaceCopyWithImpl<Place>(this as Place, _$identity);

  /// Serializes this Place to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Place;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Place&&(identical(other.chapter, _this.chapter) || other.chapter == _this.chapter)&&(identical(other.fraction, _this.fraction) || other.fraction == _this.fraction)&&(identical(other.at, _this.at) || other.at == _this.at));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Place;
  return Object.hash(runtimeType,_this.chapter,_this.fraction,_this.at);
}

@override
String toString() {
  final _this = this as Place;
  return 'Place(chapter: ${_this.chapter}, fraction: ${_this.fraction}, at: ${_this.at})';
}


}

/// @nodoc
abstract mixin class $PlaceCopyWith<$Res>  {
  factory $PlaceCopyWith(Place value, $Res Function(Place) _then) = _$PlaceCopyWithImpl;
@useResult
$Res call({
 int chapter, double fraction, String at
});




}
/// @nodoc
class _$PlaceCopyWithImpl<$Res>
    implements $PlaceCopyWith<$Res> {
  _$PlaceCopyWithImpl(this._self, this._then);

  final Place _self;
  final $Res Function(Place) _then;

/// Create a copy of Place
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? chapter = null,Object? fraction = null,Object? at = null,}) {
  return _then(Place(
chapter: null == chapter ? _self.chapter : chapter // ignore: cast_nullable_to_non_nullable
as int,fraction: null == fraction ? _self.fraction : fraction // ignore: cast_nullable_to_non_nullable
as double,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [Place].
extension PlacePatterns on Place {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Place value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Place() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Place value)  $default,){
final _that = this;
switch (_that) {
case _Place():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Place value)?  $default,){
final _that = this;
switch (_that) {
case _Place() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int chapter,  double fraction,  String at)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Place() when $default != null:
return $default(_that.chapter,_that.fraction,_that.at);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int chapter,  double fraction,  String at)  $default,) {final _that = this;
switch (_that) {
case _Place():
return $default(_that.chapter,_that.fraction,_that.at);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int chapter,  double fraction,  String at)?  $default,) {final _that = this;
switch (_that) {
case _Place() when $default != null:
return $default(_that.chapter,_that.fraction,_that.at);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Place implements Place {
  const _Place({required this.chapter, required this.fraction, required this.at});
  factory _Place.fromJson(Map<String, dynamic> json) => _$PlaceFromJson(json);

@override final  int chapter;
/// How far through that chapter's text, 0 to 1.
@override final  double fraction;
@override final  String at;

/// Create a copy of Place
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlaceCopyWith<_Place> get copyWith => __$PlaceCopyWithImpl<_Place>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlaceToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Place&&(identical(other.chapter, chapter) || other.chapter == chapter)&&(identical(other.fraction, fraction) || other.fraction == fraction)&&(identical(other.at, at) || other.at == at));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,chapter,fraction,at);
}

@override
String toString() {
    return 'Place(chapter: $chapter, fraction: $fraction, at: $at)';
}


}

/// @nodoc
abstract mixin class _$PlaceCopyWith<$Res> implements $PlaceCopyWith<$Res> {
  factory _$PlaceCopyWith(_Place value, $Res Function(_Place) _then) = __$PlaceCopyWithImpl;
@override @useResult
$Res call({
 int chapter, double fraction, String at
});




}
/// @nodoc
class __$PlaceCopyWithImpl<$Res>
    implements _$PlaceCopyWith<$Res> {
  __$PlaceCopyWithImpl(this._self, this._then);

  final _Place _self;
  final $Res Function(_Place) _then;

/// Create a copy of Place
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? chapter = null,Object? fraction = null,Object? at = null,}) {
  return _then(_Place(
chapter: null == chapter ? _self.chapter : chapter // ignore: cast_nullable_to_non_nullable
as int,fraction: null == fraction ? _self.fraction : fraction // ignore: cast_nullable_to_non_nullable
as double,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$Entry {

 Work get work;@JsonKey(unknownEnumValue: Shelf.toRead) Shelf get status; int get lastChapter; int get unreadChapters; int get newChapters; bool get newlyComplete; String get addedAt; Place? get place; int? get unreadWords; int? get newWords; int? get rating; String? get note;@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? get signal; List<String> get aspects; String? get startedAt; String? get finishedAt; String? get progressAt;
/// Create a copy of Entry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EntryCopyWith<Entry> get copyWith => _$EntryCopyWithImpl<Entry>(this as Entry, _$identity);

  /// Serializes this Entry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Entry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Entry&&(identical(other.work, _this.work) || other.work == _this.work)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.lastChapter, _this.lastChapter) || other.lastChapter == _this.lastChapter)&&(identical(other.unreadChapters, _this.unreadChapters) || other.unreadChapters == _this.unreadChapters)&&(identical(other.newChapters, _this.newChapters) || other.newChapters == _this.newChapters)&&(identical(other.newlyComplete, _this.newlyComplete) || other.newlyComplete == _this.newlyComplete)&&(identical(other.addedAt, _this.addedAt) || other.addedAt == _this.addedAt)&&(identical(other.place, _this.place) || other.place == _this.place)&&(identical(other.unreadWords, _this.unreadWords) || other.unreadWords == _this.unreadWords)&&(identical(other.newWords, _this.newWords) || other.newWords == _this.newWords)&&(identical(other.rating, _this.rating) || other.rating == _this.rating)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.signal, _this.signal) || other.signal == _this.signal)&&const DeepCollectionEquality().equals(other.aspects, _this.aspects)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.finishedAt, _this.finishedAt) || other.finishedAt == _this.finishedAt)&&(identical(other.progressAt, _this.progressAt) || other.progressAt == _this.progressAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Entry;
  return Object.hash(runtimeType,_this.work,_this.status,_this.lastChapter,_this.unreadChapters,_this.newChapters,_this.newlyComplete,_this.addedAt,_this.place,_this.unreadWords,_this.newWords,_this.rating,_this.note,_this.signal,const DeepCollectionEquality().hash(_this.aspects),_this.startedAt,_this.finishedAt,_this.progressAt);
}

@override
String toString() {
  final _this = this as Entry;
  return 'Entry(work: ${_this.work}, status: ${_this.status}, lastChapter: ${_this.lastChapter}, unreadChapters: ${_this.unreadChapters}, newChapters: ${_this.newChapters}, newlyComplete: ${_this.newlyComplete}, addedAt: ${_this.addedAt}, place: ${_this.place}, unreadWords: ${_this.unreadWords}, newWords: ${_this.newWords}, rating: ${_this.rating}, note: ${_this.note}, signal: ${_this.signal}, aspects: ${_this.aspects}, startedAt: ${_this.startedAt}, finishedAt: ${_this.finishedAt}, progressAt: ${_this.progressAt})';
}


}

/// @nodoc
abstract mixin class $EntryCopyWith<$Res>  {
  factory $EntryCopyWith(Entry value, $Res Function(Entry) _then) = _$EntryCopyWithImpl;
@useResult
$Res call({
 Work work,@JsonKey(unknownEnumValue: Shelf.toRead) Shelf status, int lastChapter, int unreadChapters, int newChapters, bool newlyComplete, String addedAt, Place? place, int? unreadWords, int? newWords, int? rating, String? note,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? signal, List<String> aspects, String? startedAt, String? finishedAt, String? progressAt
});


$WorkCopyWith<$Res> get work;$PlaceCopyWith<$Res>? get place;

}
/// @nodoc
class _$EntryCopyWithImpl<$Res>
    implements $EntryCopyWith<$Res> {
  _$EntryCopyWithImpl(this._self, this._then);

  final Entry _self;
  final $Res Function(Entry) _then;

/// Create a copy of Entry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? work = null,Object? status = null,Object? lastChapter = null,Object? unreadChapters = null,Object? newChapters = null,Object? newlyComplete = null,Object? addedAt = null,Object? place = freezed,Object? unreadWords = freezed,Object? newWords = freezed,Object? rating = freezed,Object? note = freezed,Object? signal = freezed,Object? aspects = null,Object? startedAt = freezed,Object? finishedAt = freezed,Object? progressAt = freezed,}) {
  return _then(Entry(
work: null == work ? _self.work : work // ignore: cast_nullable_to_non_nullable
as Work,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as Shelf,lastChapter: null == lastChapter ? _self.lastChapter : lastChapter // ignore: cast_nullable_to_non_nullable
as int,unreadChapters: null == unreadChapters ? _self.unreadChapters : unreadChapters // ignore: cast_nullable_to_non_nullable
as int,newChapters: null == newChapters ? _self.newChapters : newChapters // ignore: cast_nullable_to_non_nullable
as int,newlyComplete: null == newlyComplete ? _self.newlyComplete : newlyComplete // ignore: cast_nullable_to_non_nullable
as bool,addedAt: null == addedAt ? _self.addedAt : addedAt // ignore: cast_nullable_to_non_nullable
as String,place: freezed == place ? _self.place : place // ignore: cast_nullable_to_non_nullable
as Place?,unreadWords: freezed == unreadWords ? _self.unreadWords : unreadWords // ignore: cast_nullable_to_non_nullable
as int?,newWords: freezed == newWords ? _self.newWords : newWords // ignore: cast_nullable_to_non_nullable
as int?,rating: freezed == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as int?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,signal: freezed == signal ? _self.signal : signal // ignore: cast_nullable_to_non_nullable
as Steer?,aspects: null == aspects ? _self.aspects : aspects // ignore: cast_nullable_to_non_nullable
as List<String>,startedAt: freezed == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as String?,finishedAt: freezed == finishedAt ? _self.finishedAt : finishedAt // ignore: cast_nullable_to_non_nullable
as String?,progressAt: freezed == progressAt ? _self.progressAt : progressAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of Entry
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkCopyWith<$Res> get work {
  
  return $WorkCopyWith<$Res>(_self.work, (value) {
    return _then(_self.copyWith(work: value));
  });
}/// Create a copy of Entry
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlaceCopyWith<$Res>? get place {
    if (_self.place == null) {
    return null;
  }

  return $PlaceCopyWith<$Res>(_self.place!, (value) {
    return _then(_self.copyWith(place: value));
  });
}
}


/// Adds pattern-matching-related methods to [Entry].
extension EntryPatterns on Entry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Entry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Entry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Entry value)  $default,){
final _that = this;
switch (_that) {
case _Entry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Entry value)?  $default,){
final _that = this;
switch (_that) {
case _Entry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Work work, @JsonKey(unknownEnumValue: Shelf.toRead)  Shelf status,  int lastChapter,  int unreadChapters,  int newChapters,  bool newlyComplete,  String addedAt,  Place? place,  int? unreadWords,  int? newWords,  int? rating,  String? note, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Steer? signal,  List<String> aspects,  String? startedAt,  String? finishedAt,  String? progressAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Entry() when $default != null:
return $default(_that.work,_that.status,_that.lastChapter,_that.unreadChapters,_that.newChapters,_that.newlyComplete,_that.addedAt,_that.place,_that.unreadWords,_that.newWords,_that.rating,_that.note,_that.signal,_that.aspects,_that.startedAt,_that.finishedAt,_that.progressAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Work work, @JsonKey(unknownEnumValue: Shelf.toRead)  Shelf status,  int lastChapter,  int unreadChapters,  int newChapters,  bool newlyComplete,  String addedAt,  Place? place,  int? unreadWords,  int? newWords,  int? rating,  String? note, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Steer? signal,  List<String> aspects,  String? startedAt,  String? finishedAt,  String? progressAt)  $default,) {final _that = this;
switch (_that) {
case _Entry():
return $default(_that.work,_that.status,_that.lastChapter,_that.unreadChapters,_that.newChapters,_that.newlyComplete,_that.addedAt,_that.place,_that.unreadWords,_that.newWords,_that.rating,_that.note,_that.signal,_that.aspects,_that.startedAt,_that.finishedAt,_that.progressAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Work work, @JsonKey(unknownEnumValue: Shelf.toRead)  Shelf status,  int lastChapter,  int unreadChapters,  int newChapters,  bool newlyComplete,  String addedAt,  Place? place,  int? unreadWords,  int? newWords,  int? rating,  String? note, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Steer? signal,  List<String> aspects,  String? startedAt,  String? finishedAt,  String? progressAt)?  $default,) {final _that = this;
switch (_that) {
case _Entry() when $default != null:
return $default(_that.work,_that.status,_that.lastChapter,_that.unreadChapters,_that.newChapters,_that.newlyComplete,_that.addedAt,_that.place,_that.unreadWords,_that.newWords,_that.rating,_that.note,_that.signal,_that.aspects,_that.startedAt,_that.finishedAt,_that.progressAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Entry implements Entry {
  const _Entry({required this.work, @JsonKey(unknownEnumValue: Shelf.toRead) required this.status, required this.lastChapter, required this.unreadChapters, required this.newChapters, required this.newlyComplete, required this.addedAt, this.place, this.unreadWords, this.newWords, this.rating, this.note, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.signal,  List<String> aspects = const <String>[], this.startedAt, this.finishedAt, this.progressAt}): _aspects = aspects;
  factory _Entry.fromJson(Map<String, dynamic> json) => _$EntryFromJson(json);

@override final  Work work;
@override@JsonKey(unknownEnumValue: Shelf.toRead) final  Shelf status;
@override final  int lastChapter;
@override final  int unreadChapters;
@override final  int newChapters;
@override final  bool newlyComplete;
@override final  String addedAt;
@override final  Place? place;
@override final  int? unreadWords;
@override final  int? newWords;
@override final  int? rating;
@override final  String? note;
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  Steer? signal;
 final  List<String> _aspects;
@override@JsonKey() List<String> get aspects {
  if (_aspects is EqualUnmodifiableListView) return _aspects;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_aspects);
}

@override final  String? startedAt;
@override final  String? finishedAt;
@override final  String? progressAt;

/// Create a copy of Entry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EntryCopyWith<_Entry> get copyWith => __$EntryCopyWithImpl<_Entry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EntryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Entry&&(identical(other.work, work) || other.work == work)&&(identical(other.status, status) || other.status == status)&&(identical(other.lastChapter, lastChapter) || other.lastChapter == lastChapter)&&(identical(other.unreadChapters, unreadChapters) || other.unreadChapters == unreadChapters)&&(identical(other.newChapters, newChapters) || other.newChapters == newChapters)&&(identical(other.newlyComplete, newlyComplete) || other.newlyComplete == newlyComplete)&&(identical(other.addedAt, addedAt) || other.addedAt == addedAt)&&(identical(other.place, place) || other.place == place)&&(identical(other.unreadWords, unreadWords) || other.unreadWords == unreadWords)&&(identical(other.newWords, newWords) || other.newWords == newWords)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.note, note) || other.note == note)&&(identical(other.signal, signal) || other.signal == signal)&&const DeepCollectionEquality().equals(other.aspects, _aspects)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.finishedAt, finishedAt) || other.finishedAt == finishedAt)&&(identical(other.progressAt, progressAt) || other.progressAt == progressAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,work,status,lastChapter,unreadChapters,newChapters,newlyComplete,addedAt,place,unreadWords,newWords,rating,note,signal,const DeepCollectionEquality().hash(_aspects),startedAt,finishedAt,progressAt);
}

@override
String toString() {
    return 'Entry(work: $work, status: $status, lastChapter: $lastChapter, unreadChapters: $unreadChapters, newChapters: $newChapters, newlyComplete: $newlyComplete, addedAt: $addedAt, place: $place, unreadWords: $unreadWords, newWords: $newWords, rating: $rating, note: $note, signal: $signal, aspects: $aspects, startedAt: $startedAt, finishedAt: $finishedAt, progressAt: $progressAt)';
}


}

/// @nodoc
abstract mixin class _$EntryCopyWith<$Res> implements $EntryCopyWith<$Res> {
  factory _$EntryCopyWith(_Entry value, $Res Function(_Entry) _then) = __$EntryCopyWithImpl;
@override @useResult
$Res call({
 Work work,@JsonKey(unknownEnumValue: Shelf.toRead) Shelf status, int lastChapter, int unreadChapters, int newChapters, bool newlyComplete, String addedAt, Place? place, int? unreadWords, int? newWords, int? rating, String? note,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? signal, List<String> aspects, String? startedAt, String? finishedAt, String? progressAt
});


@override $WorkCopyWith<$Res> get work;@override $PlaceCopyWith<$Res>? get place;

}
/// @nodoc
class __$EntryCopyWithImpl<$Res>
    implements _$EntryCopyWith<$Res> {
  __$EntryCopyWithImpl(this._self, this._then);

  final _Entry _self;
  final $Res Function(_Entry) _then;

/// Create a copy of Entry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? work = null,Object? status = null,Object? lastChapter = null,Object? unreadChapters = null,Object? newChapters = null,Object? newlyComplete = null,Object? addedAt = null,Object? place = freezed,Object? unreadWords = freezed,Object? newWords = freezed,Object? rating = freezed,Object? note = freezed,Object? signal = freezed,Object? aspects = null,Object? startedAt = freezed,Object? finishedAt = freezed,Object? progressAt = freezed,}) {
  return _then(_Entry(
work: null == work ? _self.work : work // ignore: cast_nullable_to_non_nullable
as Work,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as Shelf,lastChapter: null == lastChapter ? _self.lastChapter : lastChapter // ignore: cast_nullable_to_non_nullable
as int,unreadChapters: null == unreadChapters ? _self.unreadChapters : unreadChapters // ignore: cast_nullable_to_non_nullable
as int,newChapters: null == newChapters ? _self.newChapters : newChapters // ignore: cast_nullable_to_non_nullable
as int,newlyComplete: null == newlyComplete ? _self.newlyComplete : newlyComplete // ignore: cast_nullable_to_non_nullable
as bool,addedAt: null == addedAt ? _self.addedAt : addedAt // ignore: cast_nullable_to_non_nullable
as String,place: freezed == place ? _self.place : place // ignore: cast_nullable_to_non_nullable
as Place?,unreadWords: freezed == unreadWords ? _self.unreadWords : unreadWords // ignore: cast_nullable_to_non_nullable
as int?,newWords: freezed == newWords ? _self.newWords : newWords // ignore: cast_nullable_to_non_nullable
as int?,rating: freezed == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as int?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,signal: freezed == signal ? _self.signal : signal // ignore: cast_nullable_to_non_nullable
as Steer?,aspects: null == aspects ? _self._aspects : aspects // ignore: cast_nullable_to_non_nullable
as List<String>,startedAt: freezed == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as String?,finishedAt: freezed == finishedAt ? _self.finishedAt : finishedAt // ignore: cast_nullable_to_non_nullable
as String?,progressAt: freezed == progressAt ? _self.progressAt : progressAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of Entry
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkCopyWith<$Res> get work {
  
  return $WorkCopyWith<$Res>(_self.work, (value) {
    return _then(_self.copyWith(work: value));
  });
}/// Create a copy of Entry
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlaceCopyWith<$Res>? get place {
    if (_self.place == null) {
    return null;
  }

  return $PlaceCopyWith<$Res>(_self.place!, (value) {
    return _then(_self.copyWith(place: value));
  });
}
}

// dart format on
