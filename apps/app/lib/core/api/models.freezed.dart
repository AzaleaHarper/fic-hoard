// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Health {

 bool get ok; Signup get signup; String? get contact;
/// Create a copy of Health
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HealthCopyWith<Health> get copyWith => _$HealthCopyWithImpl<Health>(this as Health, _$identity);

  /// Serializes this Health to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Health;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Health&&(identical(other.ok, _this.ok) || other.ok == _this.ok)&&(identical(other.signup, _this.signup) || other.signup == _this.signup)&&(identical(other.contact, _this.contact) || other.contact == _this.contact));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Health;
  return Object.hash(runtimeType,_this.ok,_this.signup,_this.contact);
}

@override
String toString() {
  final _this = this as Health;
  return 'Health(ok: ${_this.ok}, signup: ${_this.signup}, contact: ${_this.contact})';
}


}

/// @nodoc
abstract mixin class $HealthCopyWith<$Res>  {
  factory $HealthCopyWith(Health value, $Res Function(Health) _then) = _$HealthCopyWithImpl;
@useResult
$Res call({
 bool ok, Signup signup, String? contact
});




}
/// @nodoc
class _$HealthCopyWithImpl<$Res>
    implements $HealthCopyWith<$Res> {
  _$HealthCopyWithImpl(this._self, this._then);

  final Health _self;
  final $Res Function(Health) _then;

/// Create a copy of Health
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ok = null,Object? signup = null,Object? contact = freezed,}) {
  return _then(Health(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,signup: null == signup ? _self.signup : signup // ignore: cast_nullable_to_non_nullable
as Signup,contact: freezed == contact ? _self.contact : contact // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Health].
extension HealthPatterns on Health {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Health value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Health() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Health value)  $default,){
final _that = this;
switch (_that) {
case _Health():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Health value)?  $default,){
final _that = this;
switch (_that) {
case _Health() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool ok,  Signup signup,  String? contact)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Health() when $default != null:
return $default(_that.ok,_that.signup,_that.contact);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool ok,  Signup signup,  String? contact)  $default,) {final _that = this;
switch (_that) {
case _Health():
return $default(_that.ok,_that.signup,_that.contact);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool ok,  Signup signup,  String? contact)?  $default,) {final _that = this;
switch (_that) {
case _Health() when $default != null:
return $default(_that.ok,_that.signup,_that.contact);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Health implements Health {
  const _Health({required this.ok, required this.signup, this.contact});
  factory _Health.fromJson(Map<String, dynamic> json) => _$HealthFromJson(json);

@override final  bool ok;
@override final  Signup signup;
@override final  String? contact;

/// Create a copy of Health
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HealthCopyWith<_Health> get copyWith => __$HealthCopyWithImpl<_Health>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HealthToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Health&&(identical(other.ok, ok) || other.ok == ok)&&(identical(other.signup, signup) || other.signup == signup)&&(identical(other.contact, contact) || other.contact == contact));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,ok,signup,contact);
}

@override
String toString() {
    return 'Health(ok: $ok, signup: $signup, contact: $contact)';
}


}

/// @nodoc
abstract mixin class _$HealthCopyWith<$Res> implements $HealthCopyWith<$Res> {
  factory _$HealthCopyWith(_Health value, $Res Function(_Health) _then) = __$HealthCopyWithImpl;
@override @useResult
$Res call({
 bool ok, Signup signup, String? contact
});




}
/// @nodoc
class __$HealthCopyWithImpl<$Res>
    implements _$HealthCopyWith<$Res> {
  __$HealthCopyWithImpl(this._self, this._then);

  final _Health _self;
  final $Res Function(_Health) _then;

/// Create a copy of Health
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? ok = null,Object? signup = null,Object? contact = freezed,}) {
  return _then(_Health(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,signup: null == signup ? _self.signup : signup // ignore: cast_nullable_to_non_nullable
as Signup,contact: freezed == contact ? _self.contact : contact // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$SignedIn {

 String get username; String get token;
/// Create a copy of SignedIn
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SignedInCopyWith<SignedIn> get copyWith => _$SignedInCopyWithImpl<SignedIn>(this as SignedIn, _$identity);

  /// Serializes this SignedIn to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SignedIn;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SignedIn&&(identical(other.username, _this.username) || other.username == _this.username)&&(identical(other.token, _this.token) || other.token == _this.token));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SignedIn;
  return Object.hash(runtimeType,_this.username,_this.token);
}

@override
String toString() {
  final _this = this as SignedIn;
  return 'SignedIn(username: ${_this.username}, token: ${_this.token})';
}


}

/// @nodoc
abstract mixin class $SignedInCopyWith<$Res>  {
  factory $SignedInCopyWith(SignedIn value, $Res Function(SignedIn) _then) = _$SignedInCopyWithImpl;
@useResult
$Res call({
 String username, String token
});




}
/// @nodoc
class _$SignedInCopyWithImpl<$Res>
    implements $SignedInCopyWith<$Res> {
  _$SignedInCopyWithImpl(this._self, this._then);

  final SignedIn _self;
  final $Res Function(SignedIn) _then;

/// Create a copy of SignedIn
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? username = null,Object? token = null,}) {
  return _then(SignedIn(
username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SignedIn].
extension SignedInPatterns on SignedIn {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SignedIn value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SignedIn() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SignedIn value)  $default,){
final _that = this;
switch (_that) {
case _SignedIn():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SignedIn value)?  $default,){
final _that = this;
switch (_that) {
case _SignedIn() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String username,  String token)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SignedIn() when $default != null:
return $default(_that.username,_that.token);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String username,  String token)  $default,) {final _that = this;
switch (_that) {
case _SignedIn():
return $default(_that.username,_that.token);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String username,  String token)?  $default,) {final _that = this;
switch (_that) {
case _SignedIn() when $default != null:
return $default(_that.username,_that.token);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SignedIn implements SignedIn {
  const _SignedIn({required this.username, required this.token});
  factory _SignedIn.fromJson(Map<String, dynamic> json) => _$SignedInFromJson(json);

@override final  String username;
@override final  String token;

/// Create a copy of SignedIn
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SignedInCopyWith<_SignedIn> get copyWith => __$SignedInCopyWithImpl<_SignedIn>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SignedInToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SignedIn&&(identical(other.username, username) || other.username == username)&&(identical(other.token, token) || other.token == token));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,username,token);
}

@override
String toString() {
    return 'SignedIn(username: $username, token: $token)';
}


}

/// @nodoc
abstract mixin class _$SignedInCopyWith<$Res> implements $SignedInCopyWith<$Res> {
  factory _$SignedInCopyWith(_SignedIn value, $Res Function(_SignedIn) _then) = __$SignedInCopyWithImpl;
@override @useResult
$Res call({
 String username, String token
});




}
/// @nodoc
class __$SignedInCopyWithImpl<$Res>
    implements _$SignedInCopyWith<$Res> {
  __$SignedInCopyWithImpl(this._self, this._then);

  final _SignedIn _self;
  final $Res Function(_SignedIn) _then;

/// Create a copy of SignedIn
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? username = null,Object? token = null,}) {
  return _then(_SignedIn(
username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$Account {

 String get username; bool get admin; String? get email; String? get createdAt;/// How many more invites this account may make. Null: no limit.
 int? get invitesLeft;
/// Create a copy of Account
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountCopyWith<Account> get copyWith => _$AccountCopyWithImpl<Account>(this as Account, _$identity);

  /// Serializes this Account to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Account;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Account&&(identical(other.username, _this.username) || other.username == _this.username)&&(identical(other.admin, _this.admin) || other.admin == _this.admin)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.invitesLeft, _this.invitesLeft) || other.invitesLeft == _this.invitesLeft));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Account;
  return Object.hash(runtimeType,_this.username,_this.admin,_this.email,_this.createdAt,_this.invitesLeft);
}

@override
String toString() {
  final _this = this as Account;
  return 'Account(username: ${_this.username}, admin: ${_this.admin}, email: ${_this.email}, createdAt: ${_this.createdAt}, invitesLeft: ${_this.invitesLeft})';
}


}

/// @nodoc
abstract mixin class $AccountCopyWith<$Res>  {
  factory $AccountCopyWith(Account value, $Res Function(Account) _then) = _$AccountCopyWithImpl;
@useResult
$Res call({
 String username, bool admin, String? email, String? createdAt, int? invitesLeft
});




}
/// @nodoc
class _$AccountCopyWithImpl<$Res>
    implements $AccountCopyWith<$Res> {
  _$AccountCopyWithImpl(this._self, this._then);

  final Account _self;
  final $Res Function(Account) _then;

/// Create a copy of Account
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? username = null,Object? admin = null,Object? email = freezed,Object? createdAt = freezed,Object? invitesLeft = freezed,}) {
  return _then(Account(
username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,admin: null == admin ? _self.admin : admin // ignore: cast_nullable_to_non_nullable
as bool,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,invitesLeft: freezed == invitesLeft ? _self.invitesLeft : invitesLeft // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [Account].
extension AccountPatterns on Account {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Account value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Account() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Account value)  $default,){
final _that = this;
switch (_that) {
case _Account():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Account value)?  $default,){
final _that = this;
switch (_that) {
case _Account() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String username,  bool admin,  String? email,  String? createdAt,  int? invitesLeft)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Account() when $default != null:
return $default(_that.username,_that.admin,_that.email,_that.createdAt,_that.invitesLeft);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String username,  bool admin,  String? email,  String? createdAt,  int? invitesLeft)  $default,) {final _that = this;
switch (_that) {
case _Account():
return $default(_that.username,_that.admin,_that.email,_that.createdAt,_that.invitesLeft);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String username,  bool admin,  String? email,  String? createdAt,  int? invitesLeft)?  $default,) {final _that = this;
switch (_that) {
case _Account() when $default != null:
return $default(_that.username,_that.admin,_that.email,_that.createdAt,_that.invitesLeft);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Account implements Account {
  const _Account({required this.username, required this.admin, this.email, this.createdAt, this.invitesLeft});
  factory _Account.fromJson(Map<String, dynamic> json) => _$AccountFromJson(json);

@override final  String username;
@override final  bool admin;
@override final  String? email;
@override final  String? createdAt;
/// How many more invites this account may make. Null: no limit.
@override final  int? invitesLeft;

/// Create a copy of Account
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountCopyWith<_Account> get copyWith => __$AccountCopyWithImpl<_Account>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AccountToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Account&&(identical(other.username, username) || other.username == username)&&(identical(other.admin, admin) || other.admin == admin)&&(identical(other.email, email) || other.email == email)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.invitesLeft, invitesLeft) || other.invitesLeft == invitesLeft));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,username,admin,email,createdAt,invitesLeft);
}

@override
String toString() {
    return 'Account(username: $username, admin: $admin, email: $email, createdAt: $createdAt, invitesLeft: $invitesLeft)';
}


}

/// @nodoc
abstract mixin class _$AccountCopyWith<$Res> implements $AccountCopyWith<$Res> {
  factory _$AccountCopyWith(_Account value, $Res Function(_Account) _then) = __$AccountCopyWithImpl;
@override @useResult
$Res call({
 String username, bool admin, String? email, String? createdAt, int? invitesLeft
});




}
/// @nodoc
class __$AccountCopyWithImpl<$Res>
    implements _$AccountCopyWith<$Res> {
  __$AccountCopyWithImpl(this._self, this._then);

  final _Account _self;
  final $Res Function(_Account) _then;

/// Create a copy of Account
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? username = null,Object? admin = null,Object? email = freezed,Object? createdAt = freezed,Object? invitesLeft = freezed,}) {
  return _then(_Account(
username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,admin: null == admin ? _self.admin : admin // ignore: cast_nullable_to_non_nullable
as bool,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,invitesLeft: freezed == invitesLeft ? _self.invitesLeft : invitesLeft // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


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

 Work get work; Shelf get status; int get lastChapter; int get unreadChapters; int get newChapters; bool get newlyComplete; String get addedAt; Place? get place; int? get unreadWords; int? get newWords; int? get rating; String? get note;@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? get signal; List<String> get aspects; String? get startedAt; String? get finishedAt; String? get progressAt;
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
 Work work, Shelf status, int lastChapter, int unreadChapters, int newChapters, bool newlyComplete, String addedAt, Place? place, int? unreadWords, int? newWords, int? rating, String? note,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? signal, List<String> aspects, String? startedAt, String? finishedAt, String? progressAt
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Work work,  Shelf status,  int lastChapter,  int unreadChapters,  int newChapters,  bool newlyComplete,  String addedAt,  Place? place,  int? unreadWords,  int? newWords,  int? rating,  String? note, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Steer? signal,  List<String> aspects,  String? startedAt,  String? finishedAt,  String? progressAt)?  $default,{required TResult orElse(),}) {final _that = this;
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Work work,  Shelf status,  int lastChapter,  int unreadChapters,  int newChapters,  bool newlyComplete,  String addedAt,  Place? place,  int? unreadWords,  int? newWords,  int? rating,  String? note, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Steer? signal,  List<String> aspects,  String? startedAt,  String? finishedAt,  String? progressAt)  $default,) {final _that = this;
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Work work,  Shelf status,  int lastChapter,  int unreadChapters,  int newChapters,  bool newlyComplete,  String addedAt,  Place? place,  int? unreadWords,  int? newWords,  int? rating,  String? note, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  Steer? signal,  List<String> aspects,  String? startedAt,  String? finishedAt,  String? progressAt)?  $default,) {final _that = this;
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
  const _Entry({required this.work, required this.status, required this.lastChapter, required this.unreadChapters, required this.newChapters, required this.newlyComplete, required this.addedAt, this.place, this.unreadWords, this.newWords, this.rating, this.note, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.signal,  List<String> aspects = const <String>[], this.startedAt, this.finishedAt, this.progressAt}): _aspects = aspects;
  factory _Entry.fromJson(Map<String, dynamic> json) => _$EntryFromJson(json);

@override final  Work work;
@override final  Shelf status;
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
 Work work, Shelf status, int lastChapter, int unreadChapters, int newChapters, bool newlyComplete, String addedAt, Place? place, int? unreadWords, int? newWords, int? rating, String? note,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? signal, List<String> aspects, String? startedAt, String? finishedAt, String? progressAt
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
