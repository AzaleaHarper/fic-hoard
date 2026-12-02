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
mixin _$DeviceToken {

 int get id; String get name; String get createdAt;/// The moment of its first use on the last day it was used. Null: never.
 String? get lastUsedAt;
/// Create a copy of DeviceToken
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeviceTokenCopyWith<DeviceToken> get copyWith => _$DeviceTokenCopyWithImpl<DeviceToken>(this as DeviceToken, _$identity);

  /// Serializes this DeviceToken to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DeviceToken;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeviceToken&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.lastUsedAt, _this.lastUsedAt) || other.lastUsedAt == _this.lastUsedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DeviceToken;
  return Object.hash(runtimeType,_this.id,_this.name,_this.createdAt,_this.lastUsedAt);
}

@override
String toString() {
  final _this = this as DeviceToken;
  return 'DeviceToken(id: ${_this.id}, name: ${_this.name}, createdAt: ${_this.createdAt}, lastUsedAt: ${_this.lastUsedAt})';
}


}

/// @nodoc
abstract mixin class $DeviceTokenCopyWith<$Res>  {
  factory $DeviceTokenCopyWith(DeviceToken value, $Res Function(DeviceToken) _then) = _$DeviceTokenCopyWithImpl;
@useResult
$Res call({
 int id, String name, String createdAt, String? lastUsedAt
});




}
/// @nodoc
class _$DeviceTokenCopyWithImpl<$Res>
    implements $DeviceTokenCopyWith<$Res> {
  _$DeviceTokenCopyWithImpl(this._self, this._then);

  final DeviceToken _self;
  final $Res Function(DeviceToken) _then;

/// Create a copy of DeviceToken
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? createdAt = null,Object? lastUsedAt = freezed,}) {
  return _then(DeviceToken(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,lastUsedAt: freezed == lastUsedAt ? _self.lastUsedAt : lastUsedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [DeviceToken].
extension DeviceTokenPatterns on DeviceToken {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DeviceToken value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DeviceToken() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DeviceToken value)  $default,){
final _that = this;
switch (_that) {
case _DeviceToken():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DeviceToken value)?  $default,){
final _that = this;
switch (_that) {
case _DeviceToken() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String name,  String createdAt,  String? lastUsedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DeviceToken() when $default != null:
return $default(_that.id,_that.name,_that.createdAt,_that.lastUsedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String name,  String createdAt,  String? lastUsedAt)  $default,) {final _that = this;
switch (_that) {
case _DeviceToken():
return $default(_that.id,_that.name,_that.createdAt,_that.lastUsedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String name,  String createdAt,  String? lastUsedAt)?  $default,) {final _that = this;
switch (_that) {
case _DeviceToken() when $default != null:
return $default(_that.id,_that.name,_that.createdAt,_that.lastUsedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DeviceToken implements DeviceToken {
  const _DeviceToken({required this.id, required this.name, required this.createdAt, this.lastUsedAt});
  factory _DeviceToken.fromJson(Map<String, dynamic> json) => _$DeviceTokenFromJson(json);

@override final  int id;
@override final  String name;
@override final  String createdAt;
/// The moment of its first use on the last day it was used. Null: never.
@override final  String? lastUsedAt;

/// Create a copy of DeviceToken
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeviceTokenCopyWith<_DeviceToken> get copyWith => __$DeviceTokenCopyWithImpl<_DeviceToken>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DeviceTokenToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeviceToken&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.lastUsedAt, lastUsedAt) || other.lastUsedAt == lastUsedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,createdAt,lastUsedAt);
}

@override
String toString() {
    return 'DeviceToken(id: $id, name: $name, createdAt: $createdAt, lastUsedAt: $lastUsedAt)';
}


}

/// @nodoc
abstract mixin class _$DeviceTokenCopyWith<$Res> implements $DeviceTokenCopyWith<$Res> {
  factory _$DeviceTokenCopyWith(_DeviceToken value, $Res Function(_DeviceToken) _then) = __$DeviceTokenCopyWithImpl;
@override @useResult
$Res call({
 int id, String name, String createdAt, String? lastUsedAt
});




}
/// @nodoc
class __$DeviceTokenCopyWithImpl<$Res>
    implements _$DeviceTokenCopyWith<$Res> {
  __$DeviceTokenCopyWithImpl(this._self, this._then);

  final _DeviceToken _self;
  final $Res Function(_DeviceToken) _then;

/// Create a copy of DeviceToken
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? createdAt = null,Object? lastUsedAt = freezed,}) {
  return _then(_DeviceToken(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,lastUsedAt: freezed == lastUsedAt ? _self.lastUsedAt : lastUsedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$OpenSignIn {

 int get id;/// What signed in said it was: the device's name, or how it came to be.
 String get name; String get createdAt; String? get lastUsedAt;/// True for the sign-in that asked.
 bool get current;
/// Create a copy of OpenSignIn
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpenSignInCopyWith<OpenSignIn> get copyWith => _$OpenSignInCopyWithImpl<OpenSignIn>(this as OpenSignIn, _$identity);

  /// Serializes this OpenSignIn to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OpenSignIn;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpenSignIn&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.lastUsedAt, _this.lastUsedAt) || other.lastUsedAt == _this.lastUsedAt)&&(identical(other.current, _this.current) || other.current == _this.current));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OpenSignIn;
  return Object.hash(runtimeType,_this.id,_this.name,_this.createdAt,_this.lastUsedAt,_this.current);
}

@override
String toString() {
  final _this = this as OpenSignIn;
  return 'OpenSignIn(id: ${_this.id}, name: ${_this.name}, createdAt: ${_this.createdAt}, lastUsedAt: ${_this.lastUsedAt}, current: ${_this.current})';
}


}

/// @nodoc
abstract mixin class $OpenSignInCopyWith<$Res>  {
  factory $OpenSignInCopyWith(OpenSignIn value, $Res Function(OpenSignIn) _then) = _$OpenSignInCopyWithImpl;
@useResult
$Res call({
 int id, String name, String createdAt, String? lastUsedAt, bool current
});




}
/// @nodoc
class _$OpenSignInCopyWithImpl<$Res>
    implements $OpenSignInCopyWith<$Res> {
  _$OpenSignInCopyWithImpl(this._self, this._then);

  final OpenSignIn _self;
  final $Res Function(OpenSignIn) _then;

/// Create a copy of OpenSignIn
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? createdAt = null,Object? lastUsedAt = freezed,Object? current = null,}) {
  return _then(OpenSignIn(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,lastUsedAt: freezed == lastUsedAt ? _self.lastUsedAt : lastUsedAt // ignore: cast_nullable_to_non_nullable
as String?,current: null == current ? _self.current : current // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [OpenSignIn].
extension OpenSignInPatterns on OpenSignIn {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OpenSignIn value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OpenSignIn() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OpenSignIn value)  $default,){
final _that = this;
switch (_that) {
case _OpenSignIn():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OpenSignIn value)?  $default,){
final _that = this;
switch (_that) {
case _OpenSignIn() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String name,  String createdAt,  String? lastUsedAt,  bool current)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OpenSignIn() when $default != null:
return $default(_that.id,_that.name,_that.createdAt,_that.lastUsedAt,_that.current);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String name,  String createdAt,  String? lastUsedAt,  bool current)  $default,) {final _that = this;
switch (_that) {
case _OpenSignIn():
return $default(_that.id,_that.name,_that.createdAt,_that.lastUsedAt,_that.current);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String name,  String createdAt,  String? lastUsedAt,  bool current)?  $default,) {final _that = this;
switch (_that) {
case _OpenSignIn() when $default != null:
return $default(_that.id,_that.name,_that.createdAt,_that.lastUsedAt,_that.current);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OpenSignIn implements OpenSignIn {
  const _OpenSignIn({required this.id, required this.name, required this.createdAt, this.lastUsedAt, this.current = false});
  factory _OpenSignIn.fromJson(Map<String, dynamic> json) => _$OpenSignInFromJson(json);

@override final  int id;
/// What signed in said it was: the device's name, or how it came to be.
@override final  String name;
@override final  String createdAt;
@override final  String? lastUsedAt;
/// True for the sign-in that asked.
@override@JsonKey() final  bool current;

/// Create a copy of OpenSignIn
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpenSignInCopyWith<_OpenSignIn> get copyWith => __$OpenSignInCopyWithImpl<_OpenSignIn>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OpenSignInToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpenSignIn&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.lastUsedAt, lastUsedAt) || other.lastUsedAt == lastUsedAt)&&(identical(other.current, current) || other.current == current));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,createdAt,lastUsedAt,current);
}

@override
String toString() {
    return 'OpenSignIn(id: $id, name: $name, createdAt: $createdAt, lastUsedAt: $lastUsedAt, current: $current)';
}


}

/// @nodoc
abstract mixin class _$OpenSignInCopyWith<$Res> implements $OpenSignInCopyWith<$Res> {
  factory _$OpenSignInCopyWith(_OpenSignIn value, $Res Function(_OpenSignIn) _then) = __$OpenSignInCopyWithImpl;
@override @useResult
$Res call({
 int id, String name, String createdAt, String? lastUsedAt, bool current
});




}
/// @nodoc
class __$OpenSignInCopyWithImpl<$Res>
    implements _$OpenSignInCopyWith<$Res> {
  __$OpenSignInCopyWithImpl(this._self, this._then);

  final _OpenSignIn _self;
  final $Res Function(_OpenSignIn) _then;

/// Create a copy of OpenSignIn
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? createdAt = null,Object? lastUsedAt = freezed,Object? current = null,}) {
  return _then(_OpenSignIn(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,lastUsedAt: freezed == lastUsedAt ? _self.lastUsedAt : lastUsedAt // ignore: cast_nullable_to_non_nullable
as String?,current: null == current ? _self.current : current // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$Access {

 List<DeviceToken> get tokens; List<OpenSignIn> get sessions;
/// Create a copy of Access
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccessCopyWith<Access> get copyWith => _$AccessCopyWithImpl<Access>(this as Access, _$identity);

  /// Serializes this Access to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Access;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Access&&const DeepCollectionEquality().equals(other.tokens, _this.tokens)&&const DeepCollectionEquality().equals(other.sessions, _this.sessions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Access;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.tokens),const DeepCollectionEquality().hash(_this.sessions));
}

@override
String toString() {
  final _this = this as Access;
  return 'Access(tokens: ${_this.tokens}, sessions: ${_this.sessions})';
}


}

/// @nodoc
abstract mixin class $AccessCopyWith<$Res>  {
  factory $AccessCopyWith(Access value, $Res Function(Access) _then) = _$AccessCopyWithImpl;
@useResult
$Res call({
 List<DeviceToken> tokens, List<OpenSignIn> sessions
});




}
/// @nodoc
class _$AccessCopyWithImpl<$Res>
    implements $AccessCopyWith<$Res> {
  _$AccessCopyWithImpl(this._self, this._then);

  final Access _self;
  final $Res Function(Access) _then;

/// Create a copy of Access
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tokens = null,Object? sessions = null,}) {
  return _then(Access(
tokens: null == tokens ? _self.tokens : tokens // ignore: cast_nullable_to_non_nullable
as List<DeviceToken>,sessions: null == sessions ? _self.sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<OpenSignIn>,
  ));
}

}


/// Adds pattern-matching-related methods to [Access].
extension AccessPatterns on Access {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Access value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Access() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Access value)  $default,){
final _that = this;
switch (_that) {
case _Access():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Access value)?  $default,){
final _that = this;
switch (_that) {
case _Access() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<DeviceToken> tokens,  List<OpenSignIn> sessions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Access() when $default != null:
return $default(_that.tokens,_that.sessions);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<DeviceToken> tokens,  List<OpenSignIn> sessions)  $default,) {final _that = this;
switch (_that) {
case _Access():
return $default(_that.tokens,_that.sessions);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<DeviceToken> tokens,  List<OpenSignIn> sessions)?  $default,) {final _that = this;
switch (_that) {
case _Access() when $default != null:
return $default(_that.tokens,_that.sessions);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Access implements Access {
  const _Access({ List<DeviceToken> tokens = const <DeviceToken>[],  List<OpenSignIn> sessions = const <OpenSignIn>[]}): _tokens = tokens,_sessions = sessions;
  factory _Access.fromJson(Map<String, dynamic> json) => _$AccessFromJson(json);

 final  List<DeviceToken> _tokens;
@override@JsonKey() List<DeviceToken> get tokens {
  if (_tokens is EqualUnmodifiableListView) return _tokens;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tokens);
}

 final  List<OpenSignIn> _sessions;
@override@JsonKey() List<OpenSignIn> get sessions {
  if (_sessions is EqualUnmodifiableListView) return _sessions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sessions);
}


/// Create a copy of Access
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccessCopyWith<_Access> get copyWith => __$AccessCopyWithImpl<_Access>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AccessToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Access&&const DeepCollectionEquality().equals(other.tokens, _tokens)&&const DeepCollectionEquality().equals(other.sessions, _sessions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_tokens),const DeepCollectionEquality().hash(_sessions));
}

@override
String toString() {
    return 'Access(tokens: $tokens, sessions: $sessions)';
}


}

/// @nodoc
abstract mixin class _$AccessCopyWith<$Res> implements $AccessCopyWith<$Res> {
  factory _$AccessCopyWith(_Access value, $Res Function(_Access) _then) = __$AccessCopyWithImpl;
@override @useResult
$Res call({
 List<DeviceToken> tokens, List<OpenSignIn> sessions
});




}
/// @nodoc
class __$AccessCopyWithImpl<$Res>
    implements _$AccessCopyWith<$Res> {
  __$AccessCopyWithImpl(this._self, this._then);

  final _Access _self;
  final $Res Function(_Access) _then;

/// Create a copy of Access
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? tokens = null,Object? sessions = null,}) {
  return _then(_Access(
tokens: null == tokens ? _self._tokens : tokens // ignore: cast_nullable_to_non_nullable
as List<DeviceToken>,sessions: null == sessions ? _self._sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<OpenSignIn>,
  ));
}


}


/// @nodoc
mixin _$NewToken {

 int get id; String get name; String get token;
/// Create a copy of NewToken
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NewTokenCopyWith<NewToken> get copyWith => _$NewTokenCopyWithImpl<NewToken>(this as NewToken, _$identity);

  /// Serializes this NewToken to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as NewToken;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NewToken&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.token, _this.token) || other.token == _this.token));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as NewToken;
  return Object.hash(runtimeType,_this.id,_this.name,_this.token);
}

@override
String toString() {
  final _this = this as NewToken;
  return 'NewToken(id: ${_this.id}, name: ${_this.name}, token: ${_this.token})';
}


}

/// @nodoc
abstract mixin class $NewTokenCopyWith<$Res>  {
  factory $NewTokenCopyWith(NewToken value, $Res Function(NewToken) _then) = _$NewTokenCopyWithImpl;
@useResult
$Res call({
 int id, String name, String token
});




}
/// @nodoc
class _$NewTokenCopyWithImpl<$Res>
    implements $NewTokenCopyWith<$Res> {
  _$NewTokenCopyWithImpl(this._self, this._then);

  final NewToken _self;
  final $Res Function(NewToken) _then;

/// Create a copy of NewToken
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? token = null,}) {
  return _then(NewToken(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [NewToken].
extension NewTokenPatterns on NewToken {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NewToken value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NewToken() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NewToken value)  $default,){
final _that = this;
switch (_that) {
case _NewToken():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NewToken value)?  $default,){
final _that = this;
switch (_that) {
case _NewToken() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String name,  String token)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NewToken() when $default != null:
return $default(_that.id,_that.name,_that.token);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String name,  String token)  $default,) {final _that = this;
switch (_that) {
case _NewToken():
return $default(_that.id,_that.name,_that.token);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String name,  String token)?  $default,) {final _that = this;
switch (_that) {
case _NewToken() when $default != null:
return $default(_that.id,_that.name,_that.token);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _NewToken implements NewToken {
  const _NewToken({required this.id, required this.name, required this.token});
  factory _NewToken.fromJson(Map<String, dynamic> json) => _$NewTokenFromJson(json);

@override final  int id;
@override final  String name;
@override final  String token;

/// Create a copy of NewToken
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NewTokenCopyWith<_NewToken> get copyWith => __$NewTokenCopyWithImpl<_NewToken>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$NewTokenToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NewToken&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.token, token) || other.token == token));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,token);
}

@override
String toString() {
    return 'NewToken(id: $id, name: $name, token: $token)';
}


}

/// @nodoc
abstract mixin class _$NewTokenCopyWith<$Res> implements $NewTokenCopyWith<$Res> {
  factory _$NewTokenCopyWith(_NewToken value, $Res Function(_NewToken) _then) = __$NewTokenCopyWithImpl;
@override @useResult
$Res call({
 int id, String name, String token
});




}
/// @nodoc
class __$NewTokenCopyWithImpl<$Res>
    implements _$NewTokenCopyWith<$Res> {
  __$NewTokenCopyWithImpl(this._self, this._then);

  final _NewToken _self;
  final $Res Function(_NewToken) _then;

/// Create a copy of NewToken
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? token = null,}) {
  return _then(_NewToken(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$Invite {

 int get id; String get createdAt; bool get used;/// The reminder its maker wrote on it.
 String? get note;/// Who made it. Null: made from the server's command line.
 String? get by;/// Who used it. Null when unused, or when that account has gone.
 String? get usedBy;
/// Create a copy of Invite
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InviteCopyWith<Invite> get copyWith => _$InviteCopyWithImpl<Invite>(this as Invite, _$identity);

  /// Serializes this Invite to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Invite;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Invite&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.used, _this.used) || other.used == _this.used)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.by, _this.by) || other.by == _this.by)&&(identical(other.usedBy, _this.usedBy) || other.usedBy == _this.usedBy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Invite;
  return Object.hash(runtimeType,_this.id,_this.createdAt,_this.used,_this.note,_this.by,_this.usedBy);
}

@override
String toString() {
  final _this = this as Invite;
  return 'Invite(id: ${_this.id}, createdAt: ${_this.createdAt}, used: ${_this.used}, note: ${_this.note}, by: ${_this.by}, usedBy: ${_this.usedBy})';
}


}

/// @nodoc
abstract mixin class $InviteCopyWith<$Res>  {
  factory $InviteCopyWith(Invite value, $Res Function(Invite) _then) = _$InviteCopyWithImpl;
@useResult
$Res call({
 int id, String createdAt, bool used, String? note, String? by, String? usedBy
});




}
/// @nodoc
class _$InviteCopyWithImpl<$Res>
    implements $InviteCopyWith<$Res> {
  _$InviteCopyWithImpl(this._self, this._then);

  final Invite _self;
  final $Res Function(Invite) _then;

/// Create a copy of Invite
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? createdAt = null,Object? used = null,Object? note = freezed,Object? by = freezed,Object? usedBy = freezed,}) {
  return _then(Invite(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,used: null == used ? _self.used : used // ignore: cast_nullable_to_non_nullable
as bool,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,by: freezed == by ? _self.by : by // ignore: cast_nullable_to_non_nullable
as String?,usedBy: freezed == usedBy ? _self.usedBy : usedBy // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Invite].
extension InvitePatterns on Invite {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Invite value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Invite() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Invite value)  $default,){
final _that = this;
switch (_that) {
case _Invite():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Invite value)?  $default,){
final _that = this;
switch (_that) {
case _Invite() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String createdAt,  bool used,  String? note,  String? by,  String? usedBy)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Invite() when $default != null:
return $default(_that.id,_that.createdAt,_that.used,_that.note,_that.by,_that.usedBy);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String createdAt,  bool used,  String? note,  String? by,  String? usedBy)  $default,) {final _that = this;
switch (_that) {
case _Invite():
return $default(_that.id,_that.createdAt,_that.used,_that.note,_that.by,_that.usedBy);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String createdAt,  bool used,  String? note,  String? by,  String? usedBy)?  $default,) {final _that = this;
switch (_that) {
case _Invite() when $default != null:
return $default(_that.id,_that.createdAt,_that.used,_that.note,_that.by,_that.usedBy);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Invite implements Invite {
  const _Invite({required this.id, required this.createdAt, required this.used, this.note, this.by, this.usedBy});
  factory _Invite.fromJson(Map<String, dynamic> json) => _$InviteFromJson(json);

@override final  int id;
@override final  String createdAt;
@override final  bool used;
/// The reminder its maker wrote on it.
@override final  String? note;
/// Who made it. Null: made from the server's command line.
@override final  String? by;
/// Who used it. Null when unused, or when that account has gone.
@override final  String? usedBy;

/// Create a copy of Invite
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InviteCopyWith<_Invite> get copyWith => __$InviteCopyWithImpl<_Invite>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InviteToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Invite&&(identical(other.id, id) || other.id == id)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.used, used) || other.used == used)&&(identical(other.note, note) || other.note == note)&&(identical(other.by, by) || other.by == by)&&(identical(other.usedBy, usedBy) || other.usedBy == usedBy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,createdAt,used,note,by,usedBy);
}

@override
String toString() {
    return 'Invite(id: $id, createdAt: $createdAt, used: $used, note: $note, by: $by, usedBy: $usedBy)';
}


}

/// @nodoc
abstract mixin class _$InviteCopyWith<$Res> implements $InviteCopyWith<$Res> {
  factory _$InviteCopyWith(_Invite value, $Res Function(_Invite) _then) = __$InviteCopyWithImpl;
@override @useResult
$Res call({
 int id, String createdAt, bool used, String? note, String? by, String? usedBy
});




}
/// @nodoc
class __$InviteCopyWithImpl<$Res>
    implements _$InviteCopyWith<$Res> {
  __$InviteCopyWithImpl(this._self, this._then);

  final _Invite _self;
  final $Res Function(_Invite) _then;

/// Create a copy of Invite
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? createdAt = null,Object? used = null,Object? note = freezed,Object? by = freezed,Object? usedBy = freezed,}) {
  return _then(_Invite(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,used: null == used ? _self.used : used // ignore: cast_nullable_to_non_nullable
as bool,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,by: freezed == by ? _self.by : by // ignore: cast_nullable_to_non_nullable
as String?,usedBy: freezed == usedBy ? _self.usedBy : usedBy // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$NewInvite {

 String get code; String? get note;
/// Create a copy of NewInvite
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NewInviteCopyWith<NewInvite> get copyWith => _$NewInviteCopyWithImpl<NewInvite>(this as NewInvite, _$identity);

  /// Serializes this NewInvite to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as NewInvite;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NewInvite&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as NewInvite;
  return Object.hash(runtimeType,_this.code,_this.note);
}

@override
String toString() {
  final _this = this as NewInvite;
  return 'NewInvite(code: ${_this.code}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $NewInviteCopyWith<$Res>  {
  factory $NewInviteCopyWith(NewInvite value, $Res Function(NewInvite) _then) = _$NewInviteCopyWithImpl;
@useResult
$Res call({
 String code, String? note
});




}
/// @nodoc
class _$NewInviteCopyWithImpl<$Res>
    implements $NewInviteCopyWith<$Res> {
  _$NewInviteCopyWithImpl(this._self, this._then);

  final NewInvite _self;
  final $Res Function(NewInvite) _then;

/// Create a copy of NewInvite
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? note = freezed,}) {
  return _then(NewInvite(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [NewInvite].
extension NewInvitePatterns on NewInvite {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NewInvite value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NewInvite() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NewInvite value)  $default,){
final _that = this;
switch (_that) {
case _NewInvite():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NewInvite value)?  $default,){
final _that = this;
switch (_that) {
case _NewInvite() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code,  String? note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NewInvite() when $default != null:
return $default(_that.code,_that.note);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code,  String? note)  $default,) {final _that = this;
switch (_that) {
case _NewInvite():
return $default(_that.code,_that.note);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code,  String? note)?  $default,) {final _that = this;
switch (_that) {
case _NewInvite() when $default != null:
return $default(_that.code,_that.note);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _NewInvite implements NewInvite {
  const _NewInvite({required this.code, this.note});
  factory _NewInvite.fromJson(Map<String, dynamic> json) => _$NewInviteFromJson(json);

@override final  String code;
@override final  String? note;

/// Create a copy of NewInvite
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NewInviteCopyWith<_NewInvite> get copyWith => __$NewInviteCopyWithImpl<_NewInvite>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$NewInviteToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NewInvite&&(identical(other.code, code) || other.code == code)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,code,note);
}

@override
String toString() {
    return 'NewInvite(code: $code, note: $note)';
}


}

/// @nodoc
abstract mixin class _$NewInviteCopyWith<$Res> implements $NewInviteCopyWith<$Res> {
  factory _$NewInviteCopyWith(_NewInvite value, $Res Function(_NewInvite) _then) = __$NewInviteCopyWithImpl;
@override @useResult
$Res call({
 String code, String? note
});




}
/// @nodoc
class __$NewInviteCopyWithImpl<$Res>
    implements _$NewInviteCopyWith<$Res> {
  __$NewInviteCopyWithImpl(this._self, this._then);

  final _NewInvite _self;
  final $Res Function(_NewInvite) _then;

/// Create a copy of NewInvite
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? note = freezed,}) {
  return _then(_NewInvite(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$Person {

 String get username; String get createdAt;/// The day of their last request. Null: never active.
 String? get lastActiveAt; String? get invitedBy;/// How many accounts exist because of this one: the people they
/// invited, and the people those invited.
 int get invited; bool get suspended;/// True when they help run the server.
 bool get admin;
/// Create a copy of Person
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PersonCopyWith<Person> get copyWith => _$PersonCopyWithImpl<Person>(this as Person, _$identity);

  /// Serializes this Person to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Person;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Person&&(identical(other.username, _this.username) || other.username == _this.username)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.lastActiveAt, _this.lastActiveAt) || other.lastActiveAt == _this.lastActiveAt)&&(identical(other.invitedBy, _this.invitedBy) || other.invitedBy == _this.invitedBy)&&(identical(other.invited, _this.invited) || other.invited == _this.invited)&&(identical(other.suspended, _this.suspended) || other.suspended == _this.suspended)&&(identical(other.admin, _this.admin) || other.admin == _this.admin));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Person;
  return Object.hash(runtimeType,_this.username,_this.createdAt,_this.lastActiveAt,_this.invitedBy,_this.invited,_this.suspended,_this.admin);
}

@override
String toString() {
  final _this = this as Person;
  return 'Person(username: ${_this.username}, createdAt: ${_this.createdAt}, lastActiveAt: ${_this.lastActiveAt}, invitedBy: ${_this.invitedBy}, invited: ${_this.invited}, suspended: ${_this.suspended}, admin: ${_this.admin})';
}


}

/// @nodoc
abstract mixin class $PersonCopyWith<$Res>  {
  factory $PersonCopyWith(Person value, $Res Function(Person) _then) = _$PersonCopyWithImpl;
@useResult
$Res call({
 String username, String createdAt, String? lastActiveAt, String? invitedBy, int invited, bool suspended, bool admin
});




}
/// @nodoc
class _$PersonCopyWithImpl<$Res>
    implements $PersonCopyWith<$Res> {
  _$PersonCopyWithImpl(this._self, this._then);

  final Person _self;
  final $Res Function(Person) _then;

/// Create a copy of Person
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? username = null,Object? createdAt = null,Object? lastActiveAt = freezed,Object? invitedBy = freezed,Object? invited = null,Object? suspended = null,Object? admin = null,}) {
  return _then(Person(
username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,lastActiveAt: freezed == lastActiveAt ? _self.lastActiveAt : lastActiveAt // ignore: cast_nullable_to_non_nullable
as String?,invitedBy: freezed == invitedBy ? _self.invitedBy : invitedBy // ignore: cast_nullable_to_non_nullable
as String?,invited: null == invited ? _self.invited : invited // ignore: cast_nullable_to_non_nullable
as int,suspended: null == suspended ? _self.suspended : suspended // ignore: cast_nullable_to_non_nullable
as bool,admin: null == admin ? _self.admin : admin // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Person].
extension PersonPatterns on Person {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Person value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Person() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Person value)  $default,){
final _that = this;
switch (_that) {
case _Person():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Person value)?  $default,){
final _that = this;
switch (_that) {
case _Person() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String username,  String createdAt,  String? lastActiveAt,  String? invitedBy,  int invited,  bool suspended,  bool admin)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Person() when $default != null:
return $default(_that.username,_that.createdAt,_that.lastActiveAt,_that.invitedBy,_that.invited,_that.suspended,_that.admin);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String username,  String createdAt,  String? lastActiveAt,  String? invitedBy,  int invited,  bool suspended,  bool admin)  $default,) {final _that = this;
switch (_that) {
case _Person():
return $default(_that.username,_that.createdAt,_that.lastActiveAt,_that.invitedBy,_that.invited,_that.suspended,_that.admin);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String username,  String createdAt,  String? lastActiveAt,  String? invitedBy,  int invited,  bool suspended,  bool admin)?  $default,) {final _that = this;
switch (_that) {
case _Person() when $default != null:
return $default(_that.username,_that.createdAt,_that.lastActiveAt,_that.invitedBy,_that.invited,_that.suspended,_that.admin);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Person implements Person {
  const _Person({required this.username, required this.createdAt, this.lastActiveAt, this.invitedBy, this.invited = 0, this.suspended = false, this.admin = false});
  factory _Person.fromJson(Map<String, dynamic> json) => _$PersonFromJson(json);

@override final  String username;
@override final  String createdAt;
/// The day of their last request. Null: never active.
@override final  String? lastActiveAt;
@override final  String? invitedBy;
/// How many accounts exist because of this one: the people they
/// invited, and the people those invited.
@override@JsonKey() final  int invited;
@override@JsonKey() final  bool suspended;
/// True when they help run the server.
@override@JsonKey() final  bool admin;

/// Create a copy of Person
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PersonCopyWith<_Person> get copyWith => __$PersonCopyWithImpl<_Person>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PersonToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Person&&(identical(other.username, username) || other.username == username)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.lastActiveAt, lastActiveAt) || other.lastActiveAt == lastActiveAt)&&(identical(other.invitedBy, invitedBy) || other.invitedBy == invitedBy)&&(identical(other.invited, invited) || other.invited == invited)&&(identical(other.suspended, suspended) || other.suspended == suspended)&&(identical(other.admin, admin) || other.admin == admin));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,username,createdAt,lastActiveAt,invitedBy,invited,suspended,admin);
}

@override
String toString() {
    return 'Person(username: $username, createdAt: $createdAt, lastActiveAt: $lastActiveAt, invitedBy: $invitedBy, invited: $invited, suspended: $suspended, admin: $admin)';
}


}

/// @nodoc
abstract mixin class _$PersonCopyWith<$Res> implements $PersonCopyWith<$Res> {
  factory _$PersonCopyWith(_Person value, $Res Function(_Person) _then) = __$PersonCopyWithImpl;
@override @useResult
$Res call({
 String username, String createdAt, String? lastActiveAt, String? invitedBy, int invited, bool suspended, bool admin
});




}
/// @nodoc
class __$PersonCopyWithImpl<$Res>
    implements _$PersonCopyWith<$Res> {
  __$PersonCopyWithImpl(this._self, this._then);

  final _Person _self;
  final $Res Function(_Person) _then;

/// Create a copy of Person
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? username = null,Object? createdAt = null,Object? lastActiveAt = freezed,Object? invitedBy = freezed,Object? invited = null,Object? suspended = null,Object? admin = null,}) {
  return _then(_Person(
username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,lastActiveAt: freezed == lastActiveAt ? _self.lastActiveAt : lastActiveAt // ignore: cast_nullable_to_non_nullable
as String?,invitedBy: freezed == invitedBy ? _self.invitedBy : invitedBy // ignore: cast_nullable_to_non_nullable
as String?,invited: null == invited ? _self.invited : invited // ignore: cast_nullable_to_non_nullable
as int,suspended: null == suspended ? _self.suspended : suspended // ignore: cast_nullable_to_non_nullable
as bool,admin: null == admin ? _self.admin : admin // ignore: cast_nullable_to_non_nullable
as bool,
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
mixin _$BrowseQuery {

/// Words, and words aimed at a kind of tag (`pairing:a/b`).
 String get q;/// A [Fandom.key]; null: any fandom.
 String? get fandom;/// True: only fics that are complete.
 bool get complete; BrowseOrder get sort;
/// Create a copy of BrowseQuery
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BrowseQueryCopyWith<BrowseQuery> get copyWith => _$BrowseQueryCopyWithImpl<BrowseQuery>(this as BrowseQuery, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BrowseQuery;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BrowseQuery&&(identical(other.q, _this.q) || other.q == _this.q)&&(identical(other.fandom, _this.fandom) || other.fandom == _this.fandom)&&(identical(other.complete, _this.complete) || other.complete == _this.complete)&&(identical(other.sort, _this.sort) || other.sort == _this.sort));
}


@override
int get hashCode {
  final _this = this as BrowseQuery;
  return Object.hash(runtimeType,_this.q,_this.fandom,_this.complete,_this.sort);
}

@override
String toString() {
  final _this = this as BrowseQuery;
  return 'BrowseQuery(q: ${_this.q}, fandom: ${_this.fandom}, complete: ${_this.complete}, sort: ${_this.sort})';
}


}

/// @nodoc
abstract mixin class $BrowseQueryCopyWith<$Res>  {
  factory $BrowseQueryCopyWith(BrowseQuery value, $Res Function(BrowseQuery) _then) = _$BrowseQueryCopyWithImpl;
@useResult
$Res call({
 String q, String? fandom, bool complete, BrowseOrder sort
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
@pragma('vm:prefer-inline') @override $Res call({Object? q = null,Object? fandom = freezed,Object? complete = null,Object? sort = null,}) {
  return _then(BrowseQuery(
q: null == q ? _self.q : q // ignore: cast_nullable_to_non_nullable
as String,fandom: freezed == fandom ? _self.fandom : fandom // ignore: cast_nullable_to_non_nullable
as String?,complete: null == complete ? _self.complete : complete // ignore: cast_nullable_to_non_nullable
as bool,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String q,  String? fandom,  bool complete,  BrowseOrder sort)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BrowseQuery() when $default != null:
return $default(_that.q,_that.fandom,_that.complete,_that.sort);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String q,  String? fandom,  bool complete,  BrowseOrder sort)  $default,) {final _that = this;
switch (_that) {
case _BrowseQuery():
return $default(_that.q,_that.fandom,_that.complete,_that.sort);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String q,  String? fandom,  bool complete,  BrowseOrder sort)?  $default,) {final _that = this;
switch (_that) {
case _BrowseQuery() when $default != null:
return $default(_that.q,_that.fandom,_that.complete,_that.sort);case _:
  return null;

}
}

}

/// @nodoc


class _BrowseQuery implements BrowseQuery {
  const _BrowseQuery({this.q = '', this.fandom, this.complete = false, this.sort = BrowseOrder.updated});
  

/// Words, and words aimed at a kind of tag (`pairing:a/b`).
@override@JsonKey() final  String q;
/// A [Fandom.key]; null: any fandom.
@override final  String? fandom;
/// True: only fics that are complete.
@override@JsonKey() final  bool complete;
@override@JsonKey() final  BrowseOrder sort;

/// Create a copy of BrowseQuery
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BrowseQueryCopyWith<_BrowseQuery> get copyWith => __$BrowseQueryCopyWithImpl<_BrowseQuery>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BrowseQuery&&(identical(other.q, q) || other.q == q)&&(identical(other.fandom, fandom) || other.fandom == fandom)&&(identical(other.complete, complete) || other.complete == complete)&&(identical(other.sort, sort) || other.sort == sort));
}


@override
int get hashCode {
    return Object.hash(runtimeType,q,fandom,complete,sort);
}

@override
String toString() {
    return 'BrowseQuery(q: $q, fandom: $fandom, complete: $complete, sort: $sort)';
}


}

/// @nodoc
abstract mixin class _$BrowseQueryCopyWith<$Res> implements $BrowseQueryCopyWith<$Res> {
  factory _$BrowseQueryCopyWith(_BrowseQuery value, $Res Function(_BrowseQuery) _then) = __$BrowseQueryCopyWithImpl;
@override @useResult
$Res call({
 String q, String? fandom, bool complete, BrowseOrder sort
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
@override @pragma('vm:prefer-inline') $Res call({Object? q = null,Object? fandom = freezed,Object? complete = null,Object? sort = null,}) {
  return _then(_BrowseQuery(
q: null == q ? _self.q : q // ignore: cast_nullable_to_non_nullable
as String,fandom: freezed == fandom ? _self.fandom : fandom // ignore: cast_nullable_to_non_nullable
as String?,complete: null == complete ? _self.complete : complete // ignore: cast_nullable_to_non_nullable
as bool,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as BrowseOrder,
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
