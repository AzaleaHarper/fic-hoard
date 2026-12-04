import 'package:freezed_annotation/freezed_annotation.dart';

part 'account.freezed.dart';
part 'account.g.dart';

/// How a server lets people in.
@JsonEnum()
enum Signup { open, invite, closed }

/// What `GET /v1/health` answers: that a Fic Hoard server is here.
@freezed
abstract class Health with _$Health {
  const factory({
    required bool ok,
    // A way in that a newer server has and this app does not know: this
    // app can only sign in there.
    @JsonKey(unknownEnumValue: Signup.closed) required Signup signup,
    String? contact,
  }) = _Health;

  factory fromJson(Map<String, dynamic> json) => _$HealthFromJson(json);
}

/// A sign-in: who, and the token that says so.
@freezed
abstract class SignedIn with _$SignedIn {
  const factory({required String username, required String token}) = _SignedIn;

  factory fromJson(Map<String, dynamic> json) => _$SignedInFromJson(json);
}

/// What `GET /v1/account` answers.
@freezed
abstract class Account with _$Account {
  const factory({
    required String username,
    required bool admin,
    String? email,
    String? createdAt,

    /// How many more invites this account may make. Null: no limit.
    int? invitesLeft,
  }) = _Account;

  factory fromJson(Map<String, dynamic> json) => _$AccountFromJson(json);
}

/// A token made for one device or program (an e-reader bridge, the browser
/// script): it works in the reader's hoard only, and cannot change their
/// account.
@freezed
abstract class DeviceToken with _$DeviceToken {
  const factory({
    required int id,
    required String name,
    required String createdAt,

    /// The moment of its first use on the last day it was used. Null: never.
    String? lastUsedAt,
  }) = _DeviceToken;

  factory fromJson(Map<String, dynamic> json) => _$DeviceTokenFromJson(json);
}

/// One place the reader is signed in with their password: a browser, an
/// app.
@freezed
abstract class OpenSignIn with _$OpenSignIn {
  const factory({
    required int id,

    /// What signed in said it was: the device's name, or how it came to be.
    required String name,
    required String createdAt,
    String? lastUsedAt,

    /// True for the sign-in that asked.
    @Default(false) bool current,
  }) = _OpenSignIn;

  factory fromJson(Map<String, dynamic> json) => _$OpenSignInFromJson(json);
}

/// Everything that can act as the reader (`GET /v1/tokens`).
@freezed
abstract class Access with _$Access {
  const factory({
    @Default(<DeviceToken>[]) List<DeviceToken> tokens,
    @Default(<OpenSignIn>[]) List<OpenSignIn> sessions,
  }) = _Access;

  factory fromJson(Map<String, dynamic> json) => _$AccessFromJson(json);
}

/// A device token just made. [token] is said this once and never again.
@freezed
abstract class NewToken with _$NewToken {
  const factory({
    required int id,
    required String name,
    required String token,
  }) = _NewToken;

  factory fromJson(Map<String, dynamic> json) => _$NewTokenFromJson(json);
}

/// An invite to make an account on this server. It works once.
@freezed
abstract class Invite with _$Invite {
  const factory({
    required int id,
    required String createdAt,
    required bool used,

    /// The reminder its maker wrote on it.
    String? note,

    /// Who made it. Null: made from the server's command line.
    String? by,

    /// Who used it. Null when unused, or when that account has gone.
    String? usedBy,
  }) = _Invite;

  factory fromJson(Map<String, dynamic> json) => _$InviteFromJson(json);
}

/// An invite just made. [code] is said this once and never again.
@freezed
abstract class NewInvite with _$NewInvite {
  const factory({required String code, String? note}) = _NewInvite;

  factory fromJson(Map<String, dynamic> json) => _$NewInviteFromJson(json);
}

/// What the people who run a server see of an account: never its hoard,
/// ratings, notes or reading log.
@freezed
abstract class Person with _$Person {
  const factory({
    required String username,
    required String createdAt,

    /// The day of their last request. Null: never active.
    String? lastActiveAt,
    String? invitedBy,

    /// How many accounts exist because of this one: the people they
    /// invited, and the people those invited.
    @Default(0) int invited,
    @Default(false) bool suspended,

    /// True when they help run the server.
    @Default(false) bool admin,
  }) = _Person;

  factory fromJson(Map<String, dynamic> json) => _$PersonFromJson(json);
}
