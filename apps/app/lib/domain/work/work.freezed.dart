// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'work.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Work {

 String get site; String get siteWorkId; String get url;/// Where to open the fic to carry on: the next unread chapter where the
/// site can be linked by chapter, otherwise its chapter list.
 String get readUrl; String get title; bool get complete; int? get chaptersPosted; int? get chaptersPlanned; int? get words; String? get updatedAt;/// When the catalogue last heard about this fic. Null: never.
 String? get observedAt;/// The fic's details as a client last saw them on its site.
 Map<String, dynamic> get meta;
/// Create a copy of Work
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkCopyWith<Work> get copyWith => _$WorkCopyWithImpl<Work>(this as Work, _$identity);

  /// Serializes this Work to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Work;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Work&&(identical(other.site, _this.site) || other.site == _this.site)&&(identical(other.siteWorkId, _this.siteWorkId) || other.siteWorkId == _this.siteWorkId)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.readUrl, _this.readUrl) || other.readUrl == _this.readUrl)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.complete, _this.complete) || other.complete == _this.complete)&&(identical(other.chaptersPosted, _this.chaptersPosted) || other.chaptersPosted == _this.chaptersPosted)&&(identical(other.chaptersPlanned, _this.chaptersPlanned) || other.chaptersPlanned == _this.chaptersPlanned)&&(identical(other.words, _this.words) || other.words == _this.words)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.observedAt, _this.observedAt) || other.observedAt == _this.observedAt)&&const DeepCollectionEquality().equals(other.meta, _this.meta));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Work;
  return Object.hash(runtimeType,_this.site,_this.siteWorkId,_this.url,_this.readUrl,_this.title,_this.complete,_this.chaptersPosted,_this.chaptersPlanned,_this.words,_this.updatedAt,_this.observedAt,const DeepCollectionEquality().hash(_this.meta));
}

@override
String toString() {
  final _this = this as Work;
  return 'Work(site: ${_this.site}, siteWorkId: ${_this.siteWorkId}, url: ${_this.url}, readUrl: ${_this.readUrl}, title: ${_this.title}, complete: ${_this.complete}, chaptersPosted: ${_this.chaptersPosted}, chaptersPlanned: ${_this.chaptersPlanned}, words: ${_this.words}, updatedAt: ${_this.updatedAt}, observedAt: ${_this.observedAt}, meta: ${_this.meta})';
}


}

/// @nodoc
abstract mixin class $WorkCopyWith<$Res>  {
  factory $WorkCopyWith(Work value, $Res Function(Work) _then) = _$WorkCopyWithImpl;
@useResult
$Res call({
 String site, String siteWorkId, String url, String readUrl, String title, bool complete, int? chaptersPosted, int? chaptersPlanned, int? words, String? updatedAt, String? observedAt, Map<String, dynamic> meta
});




}
/// @nodoc
class _$WorkCopyWithImpl<$Res>
    implements $WorkCopyWith<$Res> {
  _$WorkCopyWithImpl(this._self, this._then);

  final Work _self;
  final $Res Function(Work) _then;

/// Create a copy of Work
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? site = null,Object? siteWorkId = null,Object? url = null,Object? readUrl = null,Object? title = null,Object? complete = null,Object? chaptersPosted = freezed,Object? chaptersPlanned = freezed,Object? words = freezed,Object? updatedAt = freezed,Object? observedAt = freezed,Object? meta = null,}) {
  return _then(Work(
site: null == site ? _self.site : site // ignore: cast_nullable_to_non_nullable
as String,siteWorkId: null == siteWorkId ? _self.siteWorkId : siteWorkId // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,readUrl: null == readUrl ? _self.readUrl : readUrl // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,complete: null == complete ? _self.complete : complete // ignore: cast_nullable_to_non_nullable
as bool,chaptersPosted: freezed == chaptersPosted ? _self.chaptersPosted : chaptersPosted // ignore: cast_nullable_to_non_nullable
as int?,chaptersPlanned: freezed == chaptersPlanned ? _self.chaptersPlanned : chaptersPlanned // ignore: cast_nullable_to_non_nullable
as int?,words: freezed == words ? _self.words : words // ignore: cast_nullable_to_non_nullable
as int?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,observedAt: freezed == observedAt ? _self.observedAt : observedAt // ignore: cast_nullable_to_non_nullable
as String?,meta: null == meta ? _self.meta : meta // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,
  ));
}

}


/// Adds pattern-matching-related methods to [Work].
extension WorkPatterns on Work {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Work value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Work() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Work value)  $default,){
final _that = this;
switch (_that) {
case _Work():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Work value)?  $default,){
final _that = this;
switch (_that) {
case _Work() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String site,  String siteWorkId,  String url,  String readUrl,  String title,  bool complete,  int? chaptersPosted,  int? chaptersPlanned,  int? words,  String? updatedAt,  String? observedAt,  Map<String, dynamic> meta)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Work() when $default != null:
return $default(_that.site,_that.siteWorkId,_that.url,_that.readUrl,_that.title,_that.complete,_that.chaptersPosted,_that.chaptersPlanned,_that.words,_that.updatedAt,_that.observedAt,_that.meta);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String site,  String siteWorkId,  String url,  String readUrl,  String title,  bool complete,  int? chaptersPosted,  int? chaptersPlanned,  int? words,  String? updatedAt,  String? observedAt,  Map<String, dynamic> meta)  $default,) {final _that = this;
switch (_that) {
case _Work():
return $default(_that.site,_that.siteWorkId,_that.url,_that.readUrl,_that.title,_that.complete,_that.chaptersPosted,_that.chaptersPlanned,_that.words,_that.updatedAt,_that.observedAt,_that.meta);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String site,  String siteWorkId,  String url,  String readUrl,  String title,  bool complete,  int? chaptersPosted,  int? chaptersPlanned,  int? words,  String? updatedAt,  String? observedAt,  Map<String, dynamic> meta)?  $default,) {final _that = this;
switch (_that) {
case _Work() when $default != null:
return $default(_that.site,_that.siteWorkId,_that.url,_that.readUrl,_that.title,_that.complete,_that.chaptersPosted,_that.chaptersPlanned,_that.words,_that.updatedAt,_that.observedAt,_that.meta);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Work implements Work {
  const _Work({required this.site, required this.siteWorkId, required this.url, required this.readUrl, required this.title, required this.complete, this.chaptersPosted, this.chaptersPlanned, this.words, this.updatedAt, this.observedAt,  Map<String, dynamic> meta = const <String, dynamic>{}}): _meta = meta;
  factory _Work.fromJson(Map<String, dynamic> json) => _$WorkFromJson(json);

@override final  String site;
@override final  String siteWorkId;
@override final  String url;
/// Where to open the fic to carry on: the next unread chapter where the
/// site can be linked by chapter, otherwise its chapter list.
@override final  String readUrl;
@override final  String title;
@override final  bool complete;
@override final  int? chaptersPosted;
@override final  int? chaptersPlanned;
@override final  int? words;
@override final  String? updatedAt;
/// When the catalogue last heard about this fic. Null: never.
@override final  String? observedAt;
/// The fic's details as a client last saw them on its site.
 final  Map<String, dynamic> _meta;
/// The fic's details as a client last saw them on its site.
@override@JsonKey() Map<String, dynamic> get meta {
  if (_meta is EqualUnmodifiableMapView) return _meta;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_meta);
}


/// Create a copy of Work
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkCopyWith<_Work> get copyWith => __$WorkCopyWithImpl<_Work>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WorkToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Work&&(identical(other.site, site) || other.site == site)&&(identical(other.siteWorkId, siteWorkId) || other.siteWorkId == siteWorkId)&&(identical(other.url, url) || other.url == url)&&(identical(other.readUrl, readUrl) || other.readUrl == readUrl)&&(identical(other.title, title) || other.title == title)&&(identical(other.complete, complete) || other.complete == complete)&&(identical(other.chaptersPosted, chaptersPosted) || other.chaptersPosted == chaptersPosted)&&(identical(other.chaptersPlanned, chaptersPlanned) || other.chaptersPlanned == chaptersPlanned)&&(identical(other.words, words) || other.words == words)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.observedAt, observedAt) || other.observedAt == observedAt)&&const DeepCollectionEquality().equals(other.meta, _meta));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,site,siteWorkId,url,readUrl,title,complete,chaptersPosted,chaptersPlanned,words,updatedAt,observedAt,const DeepCollectionEquality().hash(_meta));
}

@override
String toString() {
    return 'Work(site: $site, siteWorkId: $siteWorkId, url: $url, readUrl: $readUrl, title: $title, complete: $complete, chaptersPosted: $chaptersPosted, chaptersPlanned: $chaptersPlanned, words: $words, updatedAt: $updatedAt, observedAt: $observedAt, meta: $meta)';
}


}

/// @nodoc
abstract mixin class _$WorkCopyWith<$Res> implements $WorkCopyWith<$Res> {
  factory _$WorkCopyWith(_Work value, $Res Function(_Work) _then) = __$WorkCopyWithImpl;
@override @useResult
$Res call({
 String site, String siteWorkId, String url, String readUrl, String title, bool complete, int? chaptersPosted, int? chaptersPlanned, int? words, String? updatedAt, String? observedAt, Map<String, dynamic> meta
});




}
/// @nodoc
class __$WorkCopyWithImpl<$Res>
    implements _$WorkCopyWith<$Res> {
  __$WorkCopyWithImpl(this._self, this._then);

  final _Work _self;
  final $Res Function(_Work) _then;

/// Create a copy of Work
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? site = null,Object? siteWorkId = null,Object? url = null,Object? readUrl = null,Object? title = null,Object? complete = null,Object? chaptersPosted = freezed,Object? chaptersPlanned = freezed,Object? words = freezed,Object? updatedAt = freezed,Object? observedAt = freezed,Object? meta = null,}) {
  return _then(_Work(
site: null == site ? _self.site : site // ignore: cast_nullable_to_non_nullable
as String,siteWorkId: null == siteWorkId ? _self.siteWorkId : siteWorkId // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,readUrl: null == readUrl ? _self.readUrl : readUrl // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,complete: null == complete ? _self.complete : complete // ignore: cast_nullable_to_non_nullable
as bool,chaptersPosted: freezed == chaptersPosted ? _self.chaptersPosted : chaptersPosted // ignore: cast_nullable_to_non_nullable
as int?,chaptersPlanned: freezed == chaptersPlanned ? _self.chaptersPlanned : chaptersPlanned // ignore: cast_nullable_to_non_nullable
as int?,words: freezed == words ? _self.words : words // ignore: cast_nullable_to_non_nullable
as int?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,observedAt: freezed == observedAt ? _self.observedAt : observedAt // ignore: cast_nullable_to_non_nullable
as String?,meta: null == meta ? _self._meta : meta // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,
  ));
}


}

/// @nodoc
mixin _$WorkRef {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkRef);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'WorkRef()';
}


}

/// @nodoc
class $WorkRefCopyWith<$Res>  {
$WorkRefCopyWith(WorkRef _, $Res Function(WorkRef) __);
}


/// Adds pattern-matching-related methods to [WorkRef].
extension WorkRefPatterns on WorkRef {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( WorkUrl value)?  url,TResult Function( WorkId value)?  id,required TResult orElse(),}){
final _that = this;
switch (_that) {
case WorkUrl() when url != null:
return url(_that);case WorkId() when id != null:
return id(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( WorkUrl value)  url,required TResult Function( WorkId value)  id,}){
final _that = this;
switch (_that) {
case WorkUrl():
return url(_that);case WorkId():
return id(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( WorkUrl value)?  url,TResult? Function( WorkId value)?  id,}){
final _that = this;
switch (_that) {
case WorkUrl() when url != null:
return url(_that);case WorkId() when id != null:
return id(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( String url)?  url,TResult Function( String site,  String siteWorkId)?  id,required TResult orElse(),}) {final _that = this;
switch (_that) {
case WorkUrl() when url != null:
return url(_that.url);case WorkId() when id != null:
return id(_that.site,_that.siteWorkId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( String url)  url,required TResult Function( String site,  String siteWorkId)  id,}) {final _that = this;
switch (_that) {
case WorkUrl():
return url(_that.url);case WorkId():
return id(_that.site,_that.siteWorkId);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( String url)?  url,TResult? Function( String site,  String siteWorkId)?  id,}) {final _that = this;
switch (_that) {
case WorkUrl() when url != null:
return url(_that.url);case WorkId() when id != null:
return id(_that.site,_that.siteWorkId);case _:
  return null;

}
}

}

/// @nodoc


class WorkUrl extends WorkRef {
  const WorkUrl(this.url): super._();
  

 final  String url;

/// Create a copy of WorkRef
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkUrlCopyWith<WorkUrl> get copyWith => _$WorkUrlCopyWithImpl<WorkUrl>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkUrl&&(identical(other.url, url) || other.url == url));
}


@override
int get hashCode {
    return Object.hash(runtimeType,url);
}

@override
String toString() {
    return 'WorkRef.url(url: $url)';
}


}

/// @nodoc
abstract mixin class $WorkUrlCopyWith<$Res> implements $WorkRefCopyWith<$Res> {
  factory $WorkUrlCopyWith(WorkUrl value, $Res Function(WorkUrl) _then) = _$WorkUrlCopyWithImpl;
@useResult
$Res call({
 String url
});




}
/// @nodoc
class _$WorkUrlCopyWithImpl<$Res>
    implements $WorkUrlCopyWith<$Res> {
  _$WorkUrlCopyWithImpl(this._self, this._then);

  final WorkUrl _self;
  final $Res Function(WorkUrl) _then;

/// Create a copy of WorkRef
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? url = null,}) {
  return _then(WorkUrl(
null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class WorkId extends WorkRef {
  const WorkId({required this.site, required this.siteWorkId}): super._();
  

 final  String site;
 final  String siteWorkId;

/// Create a copy of WorkRef
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkIdCopyWith<WorkId> get copyWith => _$WorkIdCopyWithImpl<WorkId>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkId&&(identical(other.site, site) || other.site == site)&&(identical(other.siteWorkId, siteWorkId) || other.siteWorkId == siteWorkId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,site,siteWorkId);
}

@override
String toString() {
    return 'WorkRef.id(site: $site, siteWorkId: $siteWorkId)';
}


}

/// @nodoc
abstract mixin class $WorkIdCopyWith<$Res> implements $WorkRefCopyWith<$Res> {
  factory $WorkIdCopyWith(WorkId value, $Res Function(WorkId) _then) = _$WorkIdCopyWithImpl;
@useResult
$Res call({
 String site, String siteWorkId
});




}
/// @nodoc
class _$WorkIdCopyWithImpl<$Res>
    implements $WorkIdCopyWith<$Res> {
  _$WorkIdCopyWithImpl(this._self, this._then);

  final WorkId _self;
  final $Res Function(WorkId) _then;

/// Create a copy of WorkRef
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? site = null,Object? siteWorkId = null,}) {
  return _then(WorkId(
site: null == site ? _self.site : site // ignore: cast_nullable_to_non_nullable
as String,siteWorkId: null == siteWorkId ? _self.siteWorkId : siteWorkId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
