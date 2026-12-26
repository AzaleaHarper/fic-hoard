// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'reading_log.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ReadingLog {

/// When the record begins: the day the reader's account was made.
 String get since;/// In the order the server was told.
 List<Move> get moves;
/// Create a copy of ReadingLog
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReadingLogCopyWith<ReadingLog> get copyWith => _$ReadingLogCopyWithImpl<ReadingLog>(this as ReadingLog, _$identity);

  /// Serializes this ReadingLog to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ReadingLog;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReadingLog&&(identical(other.since, _this.since) || other.since == _this.since)&&const DeepCollectionEquality().equals(other.moves, _this.moves));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ReadingLog;
  return Object.hash(runtimeType,_this.since,const DeepCollectionEquality().hash(_this.moves));
}

@override
String toString() {
  final _this = this as ReadingLog;
  return 'ReadingLog(since: ${_this.since}, moves: ${_this.moves})';
}


}

/// @nodoc
abstract mixin class $ReadingLogCopyWith<$Res>  {
  factory $ReadingLogCopyWith(ReadingLog value, $Res Function(ReadingLog) _then) = _$ReadingLogCopyWithImpl;
@useResult
$Res call({
 String since, List<Move> moves
});




}
/// @nodoc
class _$ReadingLogCopyWithImpl<$Res>
    implements $ReadingLogCopyWith<$Res> {
  _$ReadingLogCopyWithImpl(this._self, this._then);

  final ReadingLog _self;
  final $Res Function(ReadingLog) _then;

/// Create a copy of ReadingLog
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? since = null,Object? moves = null,}) {
  return _then(ReadingLog(
since: null == since ? _self.since : since // ignore: cast_nullable_to_non_nullable
as String,moves: null == moves ? _self.moves : moves // ignore: cast_nullable_to_non_nullable
as List<Move>,
  ));
}

}


/// Adds pattern-matching-related methods to [ReadingLog].
extension ReadingLogPatterns on ReadingLog {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReadingLog value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReadingLog() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReadingLog value)  $default,){
final _that = this;
switch (_that) {
case _ReadingLog():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReadingLog value)?  $default,){
final _that = this;
switch (_that) {
case _ReadingLog() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String since,  List<Move> moves)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReadingLog() when $default != null:
return $default(_that.since,_that.moves);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String since,  List<Move> moves)  $default,) {final _that = this;
switch (_that) {
case _ReadingLog():
return $default(_that.since,_that.moves);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String since,  List<Move> moves)?  $default,) {final _that = this;
switch (_that) {
case _ReadingLog() when $default != null:
return $default(_that.since,_that.moves);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ReadingLog implements ReadingLog {
  const _ReadingLog({required this.since, required  List<Move> moves}): _moves = moves;
  factory _ReadingLog.fromJson(Map<String, dynamic> json) => _$ReadingLogFromJson(json);

/// When the record begins: the day the reader's account was made.
@override final  String since;
/// In the order the server was told.
 final  List<Move> _moves;
/// In the order the server was told.
@override List<Move> get moves {
  if (_moves is EqualUnmodifiableListView) return _moves;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_moves);
}


/// Create a copy of ReadingLog
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReadingLogCopyWith<_ReadingLog> get copyWith => __$ReadingLogCopyWithImpl<_ReadingLog>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ReadingLogToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReadingLog&&(identical(other.since, since) || other.since == since)&&const DeepCollectionEquality().equals(other.moves, _moves));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,since,const DeepCollectionEquality().hash(_moves));
}

@override
String toString() {
    return 'ReadingLog(since: $since, moves: $moves)';
}


}

/// @nodoc
abstract mixin class _$ReadingLogCopyWith<$Res> implements $ReadingLogCopyWith<$Res> {
  factory _$ReadingLogCopyWith(_ReadingLog value, $Res Function(_ReadingLog) _then) = __$ReadingLogCopyWithImpl;
@override @useResult
$Res call({
 String since, List<Move> moves
});




}
/// @nodoc
class __$ReadingLogCopyWithImpl<$Res>
    implements _$ReadingLogCopyWith<$Res> {
  __$ReadingLogCopyWithImpl(this._self, this._then);

  final _ReadingLog _self;
  final $Res Function(_ReadingLog) _then;

/// Create a copy of ReadingLog
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? since = null,Object? moves = null,}) {
  return _then(_ReadingLog(
since: null == since ? _self.since : since // ignore: cast_nullable_to_non_nullable
as String,moves: null == moves ? _self._moves : moves // ignore: cast_nullable_to_non_nullable
as List<Move>,
  ));
}


}


/// @nodoc
mixin _$Move {

 String get site; String get siteWorkId;/// When it was read, as whoever told of it said.
 String get at; int get fromChapter; int get toChapter;/// What told of it: the app, a browser, an e-reader's bridge.
 String? get client;
/// Create a copy of Move
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MoveCopyWith<Move> get copyWith => _$MoveCopyWithImpl<Move>(this as Move, _$identity);

  /// Serializes this Move to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Move;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Move&&(identical(other.site, _this.site) || other.site == _this.site)&&(identical(other.siteWorkId, _this.siteWorkId) || other.siteWorkId == _this.siteWorkId)&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.fromChapter, _this.fromChapter) || other.fromChapter == _this.fromChapter)&&(identical(other.toChapter, _this.toChapter) || other.toChapter == _this.toChapter)&&(identical(other.client, _this.client) || other.client == _this.client));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Move;
  return Object.hash(runtimeType,_this.site,_this.siteWorkId,_this.at,_this.fromChapter,_this.toChapter,_this.client);
}

@override
String toString() {
  final _this = this as Move;
  return 'Move(site: ${_this.site}, siteWorkId: ${_this.siteWorkId}, at: ${_this.at}, fromChapter: ${_this.fromChapter}, toChapter: ${_this.toChapter}, client: ${_this.client})';
}


}

/// @nodoc
abstract mixin class $MoveCopyWith<$Res>  {
  factory $MoveCopyWith(Move value, $Res Function(Move) _then) = _$MoveCopyWithImpl;
@useResult
$Res call({
 String site, String siteWorkId, String at, int fromChapter, int toChapter, String? client
});




}
/// @nodoc
class _$MoveCopyWithImpl<$Res>
    implements $MoveCopyWith<$Res> {
  _$MoveCopyWithImpl(this._self, this._then);

  final Move _self;
  final $Res Function(Move) _then;

/// Create a copy of Move
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? site = null,Object? siteWorkId = null,Object? at = null,Object? fromChapter = null,Object? toChapter = null,Object? client = freezed,}) {
  return _then(Move(
site: null == site ? _self.site : site // ignore: cast_nullable_to_non_nullable
as String,siteWorkId: null == siteWorkId ? _self.siteWorkId : siteWorkId // ignore: cast_nullable_to_non_nullable
as String,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as String,fromChapter: null == fromChapter ? _self.fromChapter : fromChapter // ignore: cast_nullable_to_non_nullable
as int,toChapter: null == toChapter ? _self.toChapter : toChapter // ignore: cast_nullable_to_non_nullable
as int,client: freezed == client ? _self.client : client // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Move].
extension MovePatterns on Move {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Move value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Move() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Move value)  $default,){
final _that = this;
switch (_that) {
case _Move():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Move value)?  $default,){
final _that = this;
switch (_that) {
case _Move() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String site,  String siteWorkId,  String at,  int fromChapter,  int toChapter,  String? client)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Move() when $default != null:
return $default(_that.site,_that.siteWorkId,_that.at,_that.fromChapter,_that.toChapter,_that.client);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String site,  String siteWorkId,  String at,  int fromChapter,  int toChapter,  String? client)  $default,) {final _that = this;
switch (_that) {
case _Move():
return $default(_that.site,_that.siteWorkId,_that.at,_that.fromChapter,_that.toChapter,_that.client);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String site,  String siteWorkId,  String at,  int fromChapter,  int toChapter,  String? client)?  $default,) {final _that = this;
switch (_that) {
case _Move() when $default != null:
return $default(_that.site,_that.siteWorkId,_that.at,_that.fromChapter,_that.toChapter,_that.client);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Move implements Move {
  const _Move({required this.site, required this.siteWorkId, required this.at, required this.fromChapter, required this.toChapter, this.client});
  factory _Move.fromJson(Map<String, dynamic> json) => _$MoveFromJson(json);

@override final  String site;
@override final  String siteWorkId;
/// When it was read, as whoever told of it said.
@override final  String at;
@override final  int fromChapter;
@override final  int toChapter;
/// What told of it: the app, a browser, an e-reader's bridge.
@override final  String? client;

/// Create a copy of Move
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MoveCopyWith<_Move> get copyWith => __$MoveCopyWithImpl<_Move>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MoveToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Move&&(identical(other.site, site) || other.site == site)&&(identical(other.siteWorkId, siteWorkId) || other.siteWorkId == siteWorkId)&&(identical(other.at, at) || other.at == at)&&(identical(other.fromChapter, fromChapter) || other.fromChapter == fromChapter)&&(identical(other.toChapter, toChapter) || other.toChapter == toChapter)&&(identical(other.client, client) || other.client == client));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,site,siteWorkId,at,fromChapter,toChapter,client);
}

@override
String toString() {
    return 'Move(site: $site, siteWorkId: $siteWorkId, at: $at, fromChapter: $fromChapter, toChapter: $toChapter, client: $client)';
}


}

/// @nodoc
abstract mixin class _$MoveCopyWith<$Res> implements $MoveCopyWith<$Res> {
  factory _$MoveCopyWith(_Move value, $Res Function(_Move) _then) = __$MoveCopyWithImpl;
@override @useResult
$Res call({
 String site, String siteWorkId, String at, int fromChapter, int toChapter, String? client
});




}
/// @nodoc
class __$MoveCopyWithImpl<$Res>
    implements _$MoveCopyWith<$Res> {
  __$MoveCopyWithImpl(this._self, this._then);

  final _Move _self;
  final $Res Function(_Move) _then;

/// Create a copy of Move
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? site = null,Object? siteWorkId = null,Object? at = null,Object? fromChapter = null,Object? toChapter = null,Object? client = freezed,}) {
  return _then(_Move(
site: null == site ? _self.site : site // ignore: cast_nullable_to_non_nullable
as String,siteWorkId: null == siteWorkId ? _self.siteWorkId : siteWorkId // ignore: cast_nullable_to_non_nullable
as String,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as String,fromChapter: null == fromChapter ? _self.fromChapter : fromChapter // ignore: cast_nullable_to_non_nullable
as int,toChapter: null == toChapter ? _self.toChapter : toChapter // ignore: cast_nullable_to_non_nullable
as int,client: freezed == client ? _self.client : client // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
