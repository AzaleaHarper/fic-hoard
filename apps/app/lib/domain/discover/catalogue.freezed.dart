// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'catalogue.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Found {

 String get site; String get siteWorkId;/// Its first page on its site.
 String get url; String get title; bool get complete; int? get chaptersPosted; int? get chaptersPlanned; int? get words; String? get updatedAt; Map<String, dynamic> get meta;/// The shelf it is on, when it is in the reader's hoard.
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Shelf? get shelf;@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? get signal; List<String> get aspects;/// True once the reader has said "not interested".
 bool get hidden;
/// Create a copy of Found
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FoundCopyWith<Found> get copyWith => _$FoundCopyWithImpl<Found>(this as Found, _$identity);

  /// Serializes this Found to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Found;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Found&&(identical(other.site, _this.site) || other.site == _this.site)&&(identical(other.siteWorkId, _this.siteWorkId) || other.siteWorkId == _this.siteWorkId)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.complete, _this.complete) || other.complete == _this.complete)&&(identical(other.chaptersPosted, _this.chaptersPosted) || other.chaptersPosted == _this.chaptersPosted)&&(identical(other.chaptersPlanned, _this.chaptersPlanned) || other.chaptersPlanned == _this.chaptersPlanned)&&(identical(other.words, _this.words) || other.words == _this.words)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&const DeepCollectionEquality().equals(other.meta, _this.meta)&&(identical(other.shelf, _this.shelf) || other.shelf == _this.shelf)&&(identical(other.signal, _this.signal) || other.signal == _this.signal)&&const DeepCollectionEquality().equals(other.aspects, _this.aspects)&&(identical(other.hidden, _this.hidden) || other.hidden == _this.hidden));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Found;
  return Object.hash(runtimeType,_this.site,_this.siteWorkId,_this.url,_this.title,_this.complete,_this.chaptersPosted,_this.chaptersPlanned,_this.words,_this.updatedAt,const DeepCollectionEquality().hash(_this.meta),_this.shelf,_this.signal,const DeepCollectionEquality().hash(_this.aspects),_this.hidden);
}

@override
String toString() {
  final _this = this as Found;
  return 'Found(site: ${_this.site}, siteWorkId: ${_this.siteWorkId}, url: ${_this.url}, title: ${_this.title}, complete: ${_this.complete}, chaptersPosted: ${_this.chaptersPosted}, chaptersPlanned: ${_this.chaptersPlanned}, words: ${_this.words}, updatedAt: ${_this.updatedAt}, meta: ${_this.meta}, shelf: ${_this.shelf}, signal: ${_this.signal}, aspects: ${_this.aspects}, hidden: ${_this.hidden})';
}


}

/// @nodoc
abstract mixin class $FoundCopyWith<$Res>  {
  factory $FoundCopyWith(Found value, $Res Function(Found) _then) = _$FoundCopyWithImpl;
@useResult
$Res call({
 String site, String siteWorkId, String url, String title, bool complete, int? chaptersPosted, int? chaptersPlanned, int? words, String? updatedAt, Map<String, dynamic> meta,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Shelf? shelf,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? signal, List<String> aspects, bool hidden
});




}
/// @nodoc
class _$FoundCopyWithImpl<$Res>
    implements $FoundCopyWith<$Res> {
  _$FoundCopyWithImpl(this._self, this._then);

  final Found _self;
  final $Res Function(Found) _then;

/// Create a copy of Found
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? site = null,Object? siteWorkId = null,Object? url = null,Object? title = null,Object? complete = null,Object? chaptersPosted = freezed,Object? chaptersPlanned = freezed,Object? words = freezed,Object? updatedAt = freezed,Object? meta = null,Object? shelf = freezed,Object? signal = freezed,Object? aspects = null,Object? hidden = null,}) {
  return _then(Found(
site: null == site ? _self.site : site // ignore: cast_nullable_to_non_nullable
as String,siteWorkId: null == siteWorkId ? _self.siteWorkId : siteWorkId // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,complete: null == complete ? _self.complete : complete // ignore: cast_nullable_to_non_nullable
as bool,chaptersPosted: freezed == chaptersPosted ? _self.chaptersPosted : chaptersPosted // ignore: cast_nullable_to_non_nullable
as int?,chaptersPlanned: freezed == chaptersPlanned ? _self.chaptersPlanned : chaptersPlanned // ignore: cast_nullable_to_non_nullable
as int?,words: freezed == words ? _self.words : words // ignore: cast_nullable_to_non_nullable
as int?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,meta: null == meta ? _self.meta : meta // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,shelf: freezed == shelf ? _self.shelf : shelf // ignore: cast_nullable_to_non_nullable
as Shelf?,signal: freezed == signal ? _self.signal : signal // ignore: cast_nullable_to_non_nullable
as Steer?,aspects: null == aspects ? _self.aspects : aspects // ignore: cast_nullable_to_non_nullable
as List<String>,hidden: null == hidden ? _self.hidden : hidden // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Found].
extension FoundPatterns on Found {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Found value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Found() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Found value)  $default,){
final _that = this;
switch (_that) {
case _Found():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Found value)?  $default,){
final _that = this;
switch (_that) {
case _Found() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String site,  String siteWorkId,  String url,  String title,  bool complete,  int? chaptersPosted,  int? chaptersPlanned,  int? words,  String? updatedAt,  Map<String, dynamic> meta, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Shelf? shelf, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Steer? signal,  List<String> aspects,  bool hidden)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Found() when $default != null:
return $default(_that.site,_that.siteWorkId,_that.url,_that.title,_that.complete,_that.chaptersPosted,_that.chaptersPlanned,_that.words,_that.updatedAt,_that.meta,_that.shelf,_that.signal,_that.aspects,_that.hidden);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String site,  String siteWorkId,  String url,  String title,  bool complete,  int? chaptersPosted,  int? chaptersPlanned,  int? words,  String? updatedAt,  Map<String, dynamic> meta, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Shelf? shelf, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Steer? signal,  List<String> aspects,  bool hidden)  $default,) {final _that = this;
switch (_that) {
case _Found():
return $default(_that.site,_that.siteWorkId,_that.url,_that.title,_that.complete,_that.chaptersPosted,_that.chaptersPlanned,_that.words,_that.updatedAt,_that.meta,_that.shelf,_that.signal,_that.aspects,_that.hidden);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String site,  String siteWorkId,  String url,  String title,  bool complete,  int? chaptersPosted,  int? chaptersPlanned,  int? words,  String? updatedAt,  Map<String, dynamic> meta, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Shelf? shelf, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Steer? signal,  List<String> aspects,  bool hidden)?  $default,) {final _that = this;
switch (_that) {
case _Found() when $default != null:
return $default(_that.site,_that.siteWorkId,_that.url,_that.title,_that.complete,_that.chaptersPosted,_that.chaptersPlanned,_that.words,_that.updatedAt,_that.meta,_that.shelf,_that.signal,_that.aspects,_that.hidden);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Found implements Found {
  const _Found({required this.site, required this.siteWorkId, required this.url, required this.title, required this.complete, this.chaptersPosted, this.chaptersPlanned, this.words, this.updatedAt,  Map<String, dynamic> meta = const <String, dynamic>{}, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.shelf, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.signal,  List<String> aspects = const <String>[], this.hidden = false}): _meta = meta,_aspects = aspects;
  factory _Found.fromJson(Map<String, dynamic> json) => _$FoundFromJson(json);

@override final  String site;
@override final  String siteWorkId;
/// Its first page on its site.
@override final  String url;
@override final  String title;
@override final  bool complete;
@override final  int? chaptersPosted;
@override final  int? chaptersPlanned;
@override final  int? words;
@override final  String? updatedAt;
 final  Map<String, dynamic> _meta;
@override@JsonKey() Map<String, dynamic> get meta {
  if (_meta is EqualUnmodifiableMapView) return _meta;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_meta);
}

/// The shelf it is on, when it is in the reader's hoard.
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  Shelf? shelf;
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  Steer? signal;
 final  List<String> _aspects;
@override@JsonKey() List<String> get aspects {
  if (_aspects is EqualUnmodifiableListView) return _aspects;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_aspects);
}

/// True once the reader has said "not interested".
@override@JsonKey() final  bool hidden;

/// Create a copy of Found
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FoundCopyWith<_Found> get copyWith => __$FoundCopyWithImpl<_Found>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FoundToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Found&&(identical(other.site, site) || other.site == site)&&(identical(other.siteWorkId, siteWorkId) || other.siteWorkId == siteWorkId)&&(identical(other.url, url) || other.url == url)&&(identical(other.title, title) || other.title == title)&&(identical(other.complete, complete) || other.complete == complete)&&(identical(other.chaptersPosted, chaptersPosted) || other.chaptersPosted == chaptersPosted)&&(identical(other.chaptersPlanned, chaptersPlanned) || other.chaptersPlanned == chaptersPlanned)&&(identical(other.words, words) || other.words == words)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&const DeepCollectionEquality().equals(other.meta, _meta)&&(identical(other.shelf, shelf) || other.shelf == shelf)&&(identical(other.signal, signal) || other.signal == signal)&&const DeepCollectionEquality().equals(other.aspects, _aspects)&&(identical(other.hidden, hidden) || other.hidden == hidden));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,site,siteWorkId,url,title,complete,chaptersPosted,chaptersPlanned,words,updatedAt,const DeepCollectionEquality().hash(_meta),shelf,signal,const DeepCollectionEquality().hash(_aspects),hidden);
}

@override
String toString() {
    return 'Found(site: $site, siteWorkId: $siteWorkId, url: $url, title: $title, complete: $complete, chaptersPosted: $chaptersPosted, chaptersPlanned: $chaptersPlanned, words: $words, updatedAt: $updatedAt, meta: $meta, shelf: $shelf, signal: $signal, aspects: $aspects, hidden: $hidden)';
}


}

/// @nodoc
abstract mixin class _$FoundCopyWith<$Res> implements $FoundCopyWith<$Res> {
  factory _$FoundCopyWith(_Found value, $Res Function(_Found) _then) = __$FoundCopyWithImpl;
@override @useResult
$Res call({
 String site, String siteWorkId, String url, String title, bool complete, int? chaptersPosted, int? chaptersPlanned, int? words, String? updatedAt, Map<String, dynamic> meta,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Shelf? shelf,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? signal, List<String> aspects, bool hidden
});




}
/// @nodoc
class __$FoundCopyWithImpl<$Res>
    implements _$FoundCopyWith<$Res> {
  __$FoundCopyWithImpl(this._self, this._then);

  final _Found _self;
  final $Res Function(_Found) _then;

/// Create a copy of Found
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? site = null,Object? siteWorkId = null,Object? url = null,Object? title = null,Object? complete = null,Object? chaptersPosted = freezed,Object? chaptersPlanned = freezed,Object? words = freezed,Object? updatedAt = freezed,Object? meta = null,Object? shelf = freezed,Object? signal = freezed,Object? aspects = null,Object? hidden = null,}) {
  return _then(_Found(
site: null == site ? _self.site : site // ignore: cast_nullable_to_non_nullable
as String,siteWorkId: null == siteWorkId ? _self.siteWorkId : siteWorkId // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,complete: null == complete ? _self.complete : complete // ignore: cast_nullable_to_non_nullable
as bool,chaptersPosted: freezed == chaptersPosted ? _self.chaptersPosted : chaptersPosted // ignore: cast_nullable_to_non_nullable
as int?,chaptersPlanned: freezed == chaptersPlanned ? _self.chaptersPlanned : chaptersPlanned // ignore: cast_nullable_to_non_nullable
as int?,words: freezed == words ? _self.words : words // ignore: cast_nullable_to_non_nullable
as int?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,meta: null == meta ? _self._meta : meta // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,shelf: freezed == shelf ? _self.shelf : shelf // ignore: cast_nullable_to_non_nullable
as Shelf?,signal: freezed == signal ? _self.signal : signal // ignore: cast_nullable_to_non_nullable
as Steer?,aspects: null == aspects ? _self._aspects : aspects // ignore: cast_nullable_to_non_nullable
as List<String>,hidden: null == hidden ? _self.hidden : hidden // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$Reason {

/// fandom, relationship, tag, author or character.
 String get kind; String get tag;/// The title of the reader's fic it is shared with.
 String get because;/// True when that fic is one the reader chose "more like this" on.
 bool get explicit;
/// Create a copy of Reason
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReasonCopyWith<Reason> get copyWith => _$ReasonCopyWithImpl<Reason>(this as Reason, _$identity);

  /// Serializes this Reason to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Reason;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Reason&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.tag, _this.tag) || other.tag == _this.tag)&&(identical(other.because, _this.because) || other.because == _this.because)&&(identical(other.explicit, _this.explicit) || other.explicit == _this.explicit));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Reason;
  return Object.hash(runtimeType,_this.kind,_this.tag,_this.because,_this.explicit);
}

@override
String toString() {
  final _this = this as Reason;
  return 'Reason(kind: ${_this.kind}, tag: ${_this.tag}, because: ${_this.because}, explicit: ${_this.explicit})';
}


}

/// @nodoc
abstract mixin class $ReasonCopyWith<$Res>  {
  factory $ReasonCopyWith(Reason value, $Res Function(Reason) _then) = _$ReasonCopyWithImpl;
@useResult
$Res call({
 String kind, String tag, String because, bool explicit
});




}
/// @nodoc
class _$ReasonCopyWithImpl<$Res>
    implements $ReasonCopyWith<$Res> {
  _$ReasonCopyWithImpl(this._self, this._then);

  final Reason _self;
  final $Res Function(Reason) _then;

/// Create a copy of Reason
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? tag = null,Object? because = null,Object? explicit = null,}) {
  return _then(Reason(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,tag: null == tag ? _self.tag : tag // ignore: cast_nullable_to_non_nullable
as String,because: null == because ? _self.because : because // ignore: cast_nullable_to_non_nullable
as String,explicit: null == explicit ? _self.explicit : explicit // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Reason].
extension ReasonPatterns on Reason {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Reason value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Reason() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Reason value)  $default,){
final _that = this;
switch (_that) {
case _Reason():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Reason value)?  $default,){
final _that = this;
switch (_that) {
case _Reason() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String kind,  String tag,  String because,  bool explicit)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Reason() when $default != null:
return $default(_that.kind,_that.tag,_that.because,_that.explicit);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String kind,  String tag,  String because,  bool explicit)  $default,) {final _that = this;
switch (_that) {
case _Reason():
return $default(_that.kind,_that.tag,_that.because,_that.explicit);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String kind,  String tag,  String because,  bool explicit)?  $default,) {final _that = this;
switch (_that) {
case _Reason() when $default != null:
return $default(_that.kind,_that.tag,_that.because,_that.explicit);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Reason implements Reason {
  const _Reason({required this.kind, required this.tag, required this.because, this.explicit = false});
  factory _Reason.fromJson(Map<String, dynamic> json) => _$ReasonFromJson(json);

/// fandom, relationship, tag, author or character.
@override final  String kind;
@override final  String tag;
/// The title of the reader's fic it is shared with.
@override final  String because;
/// True when that fic is one the reader chose "more like this" on.
@override@JsonKey() final  bool explicit;

/// Create a copy of Reason
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReasonCopyWith<_Reason> get copyWith => __$ReasonCopyWithImpl<_Reason>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ReasonToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Reason&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.tag, tag) || other.tag == tag)&&(identical(other.because, because) || other.because == because)&&(identical(other.explicit, explicit) || other.explicit == explicit));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,kind,tag,because,explicit);
}

@override
String toString() {
    return 'Reason(kind: $kind, tag: $tag, because: $because, explicit: $explicit)';
}


}

/// @nodoc
abstract mixin class _$ReasonCopyWith<$Res> implements $ReasonCopyWith<$Res> {
  factory _$ReasonCopyWith(_Reason value, $Res Function(_Reason) _then) = __$ReasonCopyWithImpl;
@override @useResult
$Res call({
 String kind, String tag, String because, bool explicit
});




}
/// @nodoc
class __$ReasonCopyWithImpl<$Res>
    implements _$ReasonCopyWith<$Res> {
  __$ReasonCopyWithImpl(this._self, this._then);

  final _Reason _self;
  final $Res Function(_Reason) _then;

/// Create a copy of Reason
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? tag = null,Object? because = null,Object? explicit = null,}) {
  return _then(_Reason(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,tag: null == tag ? _self.tag : tag // ignore: cast_nullable_to_non_nullable
as String,because: null == because ? _self.because : because // ignore: cast_nullable_to_non_nullable
as String,explicit: null == explicit ? _self.explicit : explicit // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$Suggestion {

 Found get work; List<Reason> get reasons;
/// Create a copy of Suggestion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SuggestionCopyWith<Suggestion> get copyWith => _$SuggestionCopyWithImpl<Suggestion>(this as Suggestion, _$identity);

  /// Serializes this Suggestion to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Suggestion;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Suggestion&&(identical(other.work, _this.work) || other.work == _this.work)&&const DeepCollectionEquality().equals(other.reasons, _this.reasons));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Suggestion;
  return Object.hash(runtimeType,_this.work,const DeepCollectionEquality().hash(_this.reasons));
}

@override
String toString() {
  final _this = this as Suggestion;
  return 'Suggestion(work: ${_this.work}, reasons: ${_this.reasons})';
}


}

/// @nodoc
abstract mixin class $SuggestionCopyWith<$Res>  {
  factory $SuggestionCopyWith(Suggestion value, $Res Function(Suggestion) _then) = _$SuggestionCopyWithImpl;
@useResult
$Res call({
 Found work, List<Reason> reasons
});


$FoundCopyWith<$Res> get work;

}
/// @nodoc
class _$SuggestionCopyWithImpl<$Res>
    implements $SuggestionCopyWith<$Res> {
  _$SuggestionCopyWithImpl(this._self, this._then);

  final Suggestion _self;
  final $Res Function(Suggestion) _then;

/// Create a copy of Suggestion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? work = null,Object? reasons = null,}) {
  return _then(Suggestion(
work: null == work ? _self.work : work // ignore: cast_nullable_to_non_nullable
as Found,reasons: null == reasons ? _self.reasons : reasons // ignore: cast_nullable_to_non_nullable
as List<Reason>,
  ));
}
/// Create a copy of Suggestion
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FoundCopyWith<$Res> get work {
  
  return $FoundCopyWith<$Res>(_self.work, (value) {
    return _then(_self.copyWith(work: value));
  });
}
}


/// Adds pattern-matching-related methods to [Suggestion].
extension SuggestionPatterns on Suggestion {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Suggestion value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Suggestion() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Suggestion value)  $default,){
final _that = this;
switch (_that) {
case _Suggestion():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Suggestion value)?  $default,){
final _that = this;
switch (_that) {
case _Suggestion() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Found work,  List<Reason> reasons)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Suggestion() when $default != null:
return $default(_that.work,_that.reasons);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Found work,  List<Reason> reasons)  $default,) {final _that = this;
switch (_that) {
case _Suggestion():
return $default(_that.work,_that.reasons);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Found work,  List<Reason> reasons)?  $default,) {final _that = this;
switch (_that) {
case _Suggestion() when $default != null:
return $default(_that.work,_that.reasons);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Suggestion implements Suggestion {
  const _Suggestion({required this.work,  List<Reason> reasons = const <Reason>[]}): _reasons = reasons;
  factory _Suggestion.fromJson(Map<String, dynamic> json) => _$SuggestionFromJson(json);

@override final  Found work;
 final  List<Reason> _reasons;
@override@JsonKey() List<Reason> get reasons {
  if (_reasons is EqualUnmodifiableListView) return _reasons;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_reasons);
}


/// Create a copy of Suggestion
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SuggestionCopyWith<_Suggestion> get copyWith => __$SuggestionCopyWithImpl<_Suggestion>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SuggestionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Suggestion&&(identical(other.work, work) || other.work == work)&&const DeepCollectionEquality().equals(other.reasons, _reasons));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,work,const DeepCollectionEquality().hash(_reasons));
}

@override
String toString() {
    return 'Suggestion(work: $work, reasons: $reasons)';
}


}

/// @nodoc
abstract mixin class _$SuggestionCopyWith<$Res> implements $SuggestionCopyWith<$Res> {
  factory _$SuggestionCopyWith(_Suggestion value, $Res Function(_Suggestion) _then) = __$SuggestionCopyWithImpl;
@override @useResult
$Res call({
 Found work, List<Reason> reasons
});


@override $FoundCopyWith<$Res> get work;

}
/// @nodoc
class __$SuggestionCopyWithImpl<$Res>
    implements _$SuggestionCopyWith<$Res> {
  __$SuggestionCopyWithImpl(this._self, this._then);

  final _Suggestion _self;
  final $Res Function(_Suggestion) _then;

/// Create a copy of Suggestion
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? work = null,Object? reasons = null,}) {
  return _then(_Suggestion(
work: null == work ? _self.work : work // ignore: cast_nullable_to_non_nullable
as Found,reasons: null == reasons ? _self._reasons : reasons // ignore: cast_nullable_to_non_nullable
as List<Reason>,
  ));
}

/// Create a copy of Suggestion
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FoundCopyWith<$Res> get work {
  
  return $FoundCopyWith<$Res>(_self.work, (value) {
    return _then(_self.copyWith(work: value));
  });
}
}


/// @nodoc
mixin _$Suggestions {

/// How many fics the server has seen at all.
 int get catalogue;/// How many it suggests to this reader.
 int get total; List<Suggestion> get recommendations;
/// Create a copy of Suggestions
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SuggestionsCopyWith<Suggestions> get copyWith => _$SuggestionsCopyWithImpl<Suggestions>(this as Suggestions, _$identity);

  /// Serializes this Suggestions to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Suggestions;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Suggestions&&(identical(other.catalogue, _this.catalogue) || other.catalogue == _this.catalogue)&&(identical(other.total, _this.total) || other.total == _this.total)&&const DeepCollectionEquality().equals(other.recommendations, _this.recommendations));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Suggestions;
  return Object.hash(runtimeType,_this.catalogue,_this.total,const DeepCollectionEquality().hash(_this.recommendations));
}

@override
String toString() {
  final _this = this as Suggestions;
  return 'Suggestions(catalogue: ${_this.catalogue}, total: ${_this.total}, recommendations: ${_this.recommendations})';
}


}

/// @nodoc
abstract mixin class $SuggestionsCopyWith<$Res>  {
  factory $SuggestionsCopyWith(Suggestions value, $Res Function(Suggestions) _then) = _$SuggestionsCopyWithImpl;
@useResult
$Res call({
 int catalogue, int total, List<Suggestion> recommendations
});




}
/// @nodoc
class _$SuggestionsCopyWithImpl<$Res>
    implements $SuggestionsCopyWith<$Res> {
  _$SuggestionsCopyWithImpl(this._self, this._then);

  final Suggestions _self;
  final $Res Function(Suggestions) _then;

/// Create a copy of Suggestions
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? catalogue = null,Object? total = null,Object? recommendations = null,}) {
  return _then(Suggestions(
catalogue: null == catalogue ? _self.catalogue : catalogue // ignore: cast_nullable_to_non_nullable
as int,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,recommendations: null == recommendations ? _self.recommendations : recommendations // ignore: cast_nullable_to_non_nullable
as List<Suggestion>,
  ));
}

}


/// Adds pattern-matching-related methods to [Suggestions].
extension SuggestionsPatterns on Suggestions {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Suggestions value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Suggestions() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Suggestions value)  $default,){
final _that = this;
switch (_that) {
case _Suggestions():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Suggestions value)?  $default,){
final _that = this;
switch (_that) {
case _Suggestions() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int catalogue,  int total,  List<Suggestion> recommendations)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Suggestions() when $default != null:
return $default(_that.catalogue,_that.total,_that.recommendations);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int catalogue,  int total,  List<Suggestion> recommendations)  $default,) {final _that = this;
switch (_that) {
case _Suggestions():
return $default(_that.catalogue,_that.total,_that.recommendations);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int catalogue,  int total,  List<Suggestion> recommendations)?  $default,) {final _that = this;
switch (_that) {
case _Suggestions() when $default != null:
return $default(_that.catalogue,_that.total,_that.recommendations);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Suggestions implements Suggestions {
  const _Suggestions({required this.catalogue, required this.total, required  List<Suggestion> recommendations}): _recommendations = recommendations;
  factory _Suggestions.fromJson(Map<String, dynamic> json) => _$SuggestionsFromJson(json);

/// How many fics the server has seen at all.
@override final  int catalogue;
/// How many it suggests to this reader.
@override final  int total;
 final  List<Suggestion> _recommendations;
@override List<Suggestion> get recommendations {
  if (_recommendations is EqualUnmodifiableListView) return _recommendations;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_recommendations);
}


/// Create a copy of Suggestions
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SuggestionsCopyWith<_Suggestions> get copyWith => __$SuggestionsCopyWithImpl<_Suggestions>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SuggestionsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Suggestions&&(identical(other.catalogue, catalogue) || other.catalogue == catalogue)&&(identical(other.total, total) || other.total == total)&&const DeepCollectionEquality().equals(other.recommendations, _recommendations));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,catalogue,total,const DeepCollectionEquality().hash(_recommendations));
}

@override
String toString() {
    return 'Suggestions(catalogue: $catalogue, total: $total, recommendations: $recommendations)';
}


}

/// @nodoc
abstract mixin class _$SuggestionsCopyWith<$Res> implements $SuggestionsCopyWith<$Res> {
  factory _$SuggestionsCopyWith(_Suggestions value, $Res Function(_Suggestions) _then) = __$SuggestionsCopyWithImpl;
@override @useResult
$Res call({
 int catalogue, int total, List<Suggestion> recommendations
});




}
/// @nodoc
class __$SuggestionsCopyWithImpl<$Res>
    implements _$SuggestionsCopyWith<$Res> {
  __$SuggestionsCopyWithImpl(this._self, this._then);

  final _Suggestions _self;
  final $Res Function(_Suggestions) _then;

/// Create a copy of Suggestions
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? catalogue = null,Object? total = null,Object? recommendations = null,}) {
  return _then(_Suggestions(
catalogue: null == catalogue ? _self.catalogue : catalogue // ignore: cast_nullable_to_non_nullable
as int,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,recommendations: null == recommendations ? _self._recommendations : recommendations // ignore: cast_nullable_to_non_nullable
as List<Suggestion>,
  ));
}


}


/// @nodoc
mixin _$SearchPage {

/// How many fics match and are shown (those in the hoard are not).
 int get total;/// How many fics match and are in the reader's hoard.
 int get inLibrary; List<Found> get works;
/// Create a copy of SearchPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SearchPageCopyWith<SearchPage> get copyWith => _$SearchPageCopyWithImpl<SearchPage>(this as SearchPage, _$identity);

  /// Serializes this SearchPage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SearchPage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SearchPage&&(identical(other.total, _this.total) || other.total == _this.total)&&(identical(other.inLibrary, _this.inLibrary) || other.inLibrary == _this.inLibrary)&&const DeepCollectionEquality().equals(other.works, _this.works));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SearchPage;
  return Object.hash(runtimeType,_this.total,_this.inLibrary,const DeepCollectionEquality().hash(_this.works));
}

@override
String toString() {
  final _this = this as SearchPage;
  return 'SearchPage(total: ${_this.total}, inLibrary: ${_this.inLibrary}, works: ${_this.works})';
}


}

/// @nodoc
abstract mixin class $SearchPageCopyWith<$Res>  {
  factory $SearchPageCopyWith(SearchPage value, $Res Function(SearchPage) _then) = _$SearchPageCopyWithImpl;
@useResult
$Res call({
 int total, int inLibrary, List<Found> works
});




}
/// @nodoc
class _$SearchPageCopyWithImpl<$Res>
    implements $SearchPageCopyWith<$Res> {
  _$SearchPageCopyWithImpl(this._self, this._then);

  final SearchPage _self;
  final $Res Function(SearchPage) _then;

/// Create a copy of SearchPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? total = null,Object? inLibrary = null,Object? works = null,}) {
  return _then(SearchPage(
total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,inLibrary: null == inLibrary ? _self.inLibrary : inLibrary // ignore: cast_nullable_to_non_nullable
as int,works: null == works ? _self.works : works // ignore: cast_nullable_to_non_nullable
as List<Found>,
  ));
}

}


/// Adds pattern-matching-related methods to [SearchPage].
extension SearchPagePatterns on SearchPage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SearchPage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SearchPage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SearchPage value)  $default,){
final _that = this;
switch (_that) {
case _SearchPage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SearchPage value)?  $default,){
final _that = this;
switch (_that) {
case _SearchPage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int total,  int inLibrary,  List<Found> works)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SearchPage() when $default != null:
return $default(_that.total,_that.inLibrary,_that.works);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int total,  int inLibrary,  List<Found> works)  $default,) {final _that = this;
switch (_that) {
case _SearchPage():
return $default(_that.total,_that.inLibrary,_that.works);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int total,  int inLibrary,  List<Found> works)?  $default,) {final _that = this;
switch (_that) {
case _SearchPage() when $default != null:
return $default(_that.total,_that.inLibrary,_that.works);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SearchPage implements SearchPage {
  const _SearchPage({required this.total, required this.inLibrary, required  List<Found> works}): _works = works;
  factory _SearchPage.fromJson(Map<String, dynamic> json) => _$SearchPageFromJson(json);

/// How many fics match and are shown (those in the hoard are not).
@override final  int total;
/// How many fics match and are in the reader's hoard.
@override final  int inLibrary;
 final  List<Found> _works;
@override List<Found> get works {
  if (_works is EqualUnmodifiableListView) return _works;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_works);
}


/// Create a copy of SearchPage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SearchPageCopyWith<_SearchPage> get copyWith => __$SearchPageCopyWithImpl<_SearchPage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SearchPageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SearchPage&&(identical(other.total, total) || other.total == total)&&(identical(other.inLibrary, inLibrary) || other.inLibrary == inLibrary)&&const DeepCollectionEquality().equals(other.works, _works));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,total,inLibrary,const DeepCollectionEquality().hash(_works));
}

@override
String toString() {
    return 'SearchPage(total: $total, inLibrary: $inLibrary, works: $works)';
}


}

/// @nodoc
abstract mixin class _$SearchPageCopyWith<$Res> implements $SearchPageCopyWith<$Res> {
  factory _$SearchPageCopyWith(_SearchPage value, $Res Function(_SearchPage) _then) = __$SearchPageCopyWithImpl;
@override @useResult
$Res call({
 int total, int inLibrary, List<Found> works
});




}
/// @nodoc
class __$SearchPageCopyWithImpl<$Res>
    implements _$SearchPageCopyWith<$Res> {
  __$SearchPageCopyWithImpl(this._self, this._then);

  final _SearchPage _self;
  final $Res Function(_SearchPage) _then;

/// Create a copy of SearchPage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? total = null,Object? inLibrary = null,Object? works = null,}) {
  return _then(_SearchPage(
total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,inLibrary: null == inLibrary ? _self.inLibrary : inLibrary // ignore: cast_nullable_to_non_nullable
as int,works: null == works ? _self._works : works // ignore: cast_nullable_to_non_nullable
as List<Found>,
  ));
}


}


/// @nodoc
mixin _$Fandom {

/// What the server knows it by, whatever each site calls it.
 String get key; String get fandom; int get works;
/// Create a copy of Fandom
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FandomCopyWith<Fandom> get copyWith => _$FandomCopyWithImpl<Fandom>(this as Fandom, _$identity);

  /// Serializes this Fandom to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Fandom;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Fandom&&(identical(other.key, _this.key) || other.key == _this.key)&&(identical(other.fandom, _this.fandom) || other.fandom == _this.fandom)&&(identical(other.works, _this.works) || other.works == _this.works));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Fandom;
  return Object.hash(runtimeType,_this.key,_this.fandom,_this.works);
}

@override
String toString() {
  final _this = this as Fandom;
  return 'Fandom(key: ${_this.key}, fandom: ${_this.fandom}, works: ${_this.works})';
}


}

/// @nodoc
abstract mixin class $FandomCopyWith<$Res>  {
  factory $FandomCopyWith(Fandom value, $Res Function(Fandom) _then) = _$FandomCopyWithImpl;
@useResult
$Res call({
 String key, String fandom, int works
});




}
/// @nodoc
class _$FandomCopyWithImpl<$Res>
    implements $FandomCopyWith<$Res> {
  _$FandomCopyWithImpl(this._self, this._then);

  final Fandom _self;
  final $Res Function(Fandom) _then;

/// Create a copy of Fandom
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? key = null,Object? fandom = null,Object? works = null,}) {
  return _then(Fandom(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,fandom: null == fandom ? _self.fandom : fandom // ignore: cast_nullable_to_non_nullable
as String,works: null == works ? _self.works : works // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [Fandom].
extension FandomPatterns on Fandom {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Fandom value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Fandom() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Fandom value)  $default,){
final _that = this;
switch (_that) {
case _Fandom():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Fandom value)?  $default,){
final _that = this;
switch (_that) {
case _Fandom() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String key,  String fandom,  int works)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Fandom() when $default != null:
return $default(_that.key,_that.fandom,_that.works);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String key,  String fandom,  int works)  $default,) {final _that = this;
switch (_that) {
case _Fandom():
return $default(_that.key,_that.fandom,_that.works);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String key,  String fandom,  int works)?  $default,) {final _that = this;
switch (_that) {
case _Fandom() when $default != null:
return $default(_that.key,_that.fandom,_that.works);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Fandom implements Fandom {
  const _Fandom({required this.key, required this.fandom, required this.works});
  factory _Fandom.fromJson(Map<String, dynamic> json) => _$FandomFromJson(json);

/// What the server knows it by, whatever each site calls it.
@override final  String key;
@override final  String fandom;
@override final  int works;

/// Create a copy of Fandom
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FandomCopyWith<_Fandom> get copyWith => __$FandomCopyWithImpl<_Fandom>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FandomToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Fandom&&(identical(other.key, key) || other.key == key)&&(identical(other.fandom, fandom) || other.fandom == fandom)&&(identical(other.works, works) || other.works == works));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,key,fandom,works);
}

@override
String toString() {
    return 'Fandom(key: $key, fandom: $fandom, works: $works)';
}


}

/// @nodoc
abstract mixin class _$FandomCopyWith<$Res> implements $FandomCopyWith<$Res> {
  factory _$FandomCopyWith(_Fandom value, $Res Function(_Fandom) _then) = __$FandomCopyWithImpl;
@override @useResult
$Res call({
 String key, String fandom, int works
});




}
/// @nodoc
class __$FandomCopyWithImpl<$Res>
    implements _$FandomCopyWith<$Res> {
  __$FandomCopyWithImpl(this._self, this._then);

  final _Fandom _self;
  final $Res Function(_Fandom) _then;

/// Create a copy of Fandom
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? key = null,Object? fandom = null,Object? works = null,}) {
  return _then(_Fandom(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,fandom: null == fandom ? _self.fandom : fandom // ignore: cast_nullable_to_non_nullable
as String,works: null == works ? _self.works : works // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$CatalogueName {

 String get name; int get works;
/// Create a copy of CatalogueName
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CatalogueNameCopyWith<CatalogueName> get copyWith => _$CatalogueNameCopyWithImpl<CatalogueName>(this as CatalogueName, _$identity);

  /// Serializes this CatalogueName to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CatalogueName;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CatalogueName&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.works, _this.works) || other.works == _this.works));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CatalogueName;
  return Object.hash(runtimeType,_this.name,_this.works);
}

@override
String toString() {
  final _this = this as CatalogueName;
  return 'CatalogueName(name: ${_this.name}, works: ${_this.works})';
}


}

/// @nodoc
abstract mixin class $CatalogueNameCopyWith<$Res>  {
  factory $CatalogueNameCopyWith(CatalogueName value, $Res Function(CatalogueName) _then) = _$CatalogueNameCopyWithImpl;
@useResult
$Res call({
 String name, int works
});




}
/// @nodoc
class _$CatalogueNameCopyWithImpl<$Res>
    implements $CatalogueNameCopyWith<$Res> {
  _$CatalogueNameCopyWithImpl(this._self, this._then);

  final CatalogueName _self;
  final $Res Function(CatalogueName) _then;

/// Create a copy of CatalogueName
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? works = null,}) {
  return _then(CatalogueName(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,works: null == works ? _self.works : works // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [CatalogueName].
extension CatalogueNamePatterns on CatalogueName {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CatalogueName value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CatalogueName() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CatalogueName value)  $default,){
final _that = this;
switch (_that) {
case _CatalogueName():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CatalogueName value)?  $default,){
final _that = this;
switch (_that) {
case _CatalogueName() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  int works)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CatalogueName() when $default != null:
return $default(_that.name,_that.works);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  int works)  $default,) {final _that = this;
switch (_that) {
case _CatalogueName():
return $default(_that.name,_that.works);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  int works)?  $default,) {final _that = this;
switch (_that) {
case _CatalogueName() when $default != null:
return $default(_that.name,_that.works);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CatalogueName implements CatalogueName {
  const _CatalogueName({required this.name, required this.works});
  factory _CatalogueName.fromJson(Map<String, dynamic> json) => _$CatalogueNameFromJson(json);

@override final  String name;
@override final  int works;

/// Create a copy of CatalogueName
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CatalogueNameCopyWith<_CatalogueName> get copyWith => __$CatalogueNameCopyWithImpl<_CatalogueName>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CatalogueNameToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CatalogueName&&(identical(other.name, name) || other.name == name)&&(identical(other.works, works) || other.works == works));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,works);
}

@override
String toString() {
    return 'CatalogueName(name: $name, works: $works)';
}


}

/// @nodoc
abstract mixin class _$CatalogueNameCopyWith<$Res> implements $CatalogueNameCopyWith<$Res> {
  factory _$CatalogueNameCopyWith(_CatalogueName value, $Res Function(_CatalogueName) _then) = __$CatalogueNameCopyWithImpl;
@override @useResult
$Res call({
 String name, int works
});




}
/// @nodoc
class __$CatalogueNameCopyWithImpl<$Res>
    implements _$CatalogueNameCopyWith<$Res> {
  __$CatalogueNameCopyWithImpl(this._self, this._then);

  final _CatalogueName _self;
  final $Res Function(_CatalogueName) _then;

/// Create a copy of CatalogueName
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? works = null,}) {
  return _then(_CatalogueName(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,works: null == works ? _self.works : works // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$BrowseQuery {

/// What the reader typed into the search box: words, and words aimed
/// at a kind of tag (`pairing:a/b`).
 String get q;/// What the search is narrowed by: a [Filters] line
/// (`rating:teen fandom:"The Owl House"`), chosen in the form or typed.
 String get filters; BrowseOrder get sort;
/// Create a copy of BrowseQuery
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BrowseQueryCopyWith<BrowseQuery> get copyWith => _$BrowseQueryCopyWithImpl<BrowseQuery>(this as BrowseQuery, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BrowseQuery;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BrowseQuery&&(identical(other.q, _this.q) || other.q == _this.q)&&(identical(other.filters, _this.filters) || other.filters == _this.filters)&&(identical(other.sort, _this.sort) || other.sort == _this.sort));
}


@override
int get hashCode {
  final _this = this as BrowseQuery;
  return Object.hash(runtimeType,_this.q,_this.filters,_this.sort);
}

@override
String toString() {
  final _this = this as BrowseQuery;
  return 'BrowseQuery(q: ${_this.q}, filters: ${_this.filters}, sort: ${_this.sort})';
}


}

/// @nodoc
abstract mixin class $BrowseQueryCopyWith<$Res>  {
  factory $BrowseQueryCopyWith(BrowseQuery value, $Res Function(BrowseQuery) _then) = _$BrowseQueryCopyWithImpl;
@useResult
$Res call({
 String q, String filters, BrowseOrder sort
});




}
/// @nodoc
class _$BrowseQueryCopyWithImpl<$Res>
    implements $BrowseQueryCopyWith<$Res> {
  _$BrowseQueryCopyWithImpl(this._self, this._then);

  final BrowseQuery _self;
  final $Res Function(BrowseQuery) _then;

/// Create a copy of BrowseQuery
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? q = null,Object? filters = null,Object? sort = null,}) {
  return _then(BrowseQuery(
q: null == q ? _self.q : q // ignore: cast_nullable_to_non_nullable
as String,filters: null == filters ? _self.filters : filters // ignore: cast_nullable_to_non_nullable
as String,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as BrowseOrder,
  ));
}

}


/// Adds pattern-matching-related methods to [BrowseQuery].
extension BrowseQueryPatterns on BrowseQuery {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BrowseQuery value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BrowseQuery() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BrowseQuery value)  $default,){
final _that = this;
switch (_that) {
case _BrowseQuery():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BrowseQuery value)?  $default,){
final _that = this;
switch (_that) {
case _BrowseQuery() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String q,  String filters,  BrowseOrder sort)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BrowseQuery() when $default != null:
return $default(_that.q,_that.filters,_that.sort);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String q,  String filters,  BrowseOrder sort)  $default,) {final _that = this;
switch (_that) {
case _BrowseQuery():
return $default(_that.q,_that.filters,_that.sort);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String q,  String filters,  BrowseOrder sort)?  $default,) {final _that = this;
switch (_that) {
case _BrowseQuery() when $default != null:
return $default(_that.q,_that.filters,_that.sort);case _:
  return null;

}
}

}

/// @nodoc


class _BrowseQuery implements BrowseQuery {
  const _BrowseQuery({this.q = '', this.filters = '', this.sort = BrowseOrder.updated});
  

/// What the reader typed into the search box: words, and words aimed
/// at a kind of tag (`pairing:a/b`).
@override@JsonKey() final  String q;
/// What the search is narrowed by: a [Filters] line
/// (`rating:teen fandom:"The Owl House"`), chosen in the form or typed.
@override@JsonKey() final  String filters;
@override@JsonKey() final  BrowseOrder sort;

/// Create a copy of BrowseQuery
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BrowseQueryCopyWith<_BrowseQuery> get copyWith => __$BrowseQueryCopyWithImpl<_BrowseQuery>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BrowseQuery&&(identical(other.q, q) || other.q == q)&&(identical(other.filters, filters) || other.filters == filters)&&(identical(other.sort, sort) || other.sort == sort));
}


@override
int get hashCode {
    return Object.hash(runtimeType,q,filters,sort);
}

@override
String toString() {
    return 'BrowseQuery(q: $q, filters: $filters, sort: $sort)';
}


}

/// @nodoc
abstract mixin class _$BrowseQueryCopyWith<$Res> implements $BrowseQueryCopyWith<$Res> {
  factory _$BrowseQueryCopyWith(_BrowseQuery value, $Res Function(_BrowseQuery) _then) = __$BrowseQueryCopyWithImpl;
@override @useResult
$Res call({
 String q, String filters, BrowseOrder sort
});




}
/// @nodoc
class __$BrowseQueryCopyWithImpl<$Res>
    implements _$BrowseQueryCopyWith<$Res> {
  __$BrowseQueryCopyWithImpl(this._self, this._then);

  final _BrowseQuery _self;
  final $Res Function(_BrowseQuery) _then;

/// Create a copy of BrowseQuery
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? q = null,Object? filters = null,Object? sort = null,}) {
  return _then(_BrowseQuery(
q: null == q ? _self.q : q // ignore: cast_nullable_to_non_nullable
as String,filters: null == filters ? _self.filters : filters // ignore: cast_nullable_to_non_nullable
as String,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as BrowseOrder,
  ));
}


}

// dart format on
