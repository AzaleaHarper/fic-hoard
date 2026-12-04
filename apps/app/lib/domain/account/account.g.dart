// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Health _$HealthFromJson(Map<String, dynamic> json) => _Health(
  ok: json['ok'] as bool,
  signup: $enumDecode(
    _$SignupEnumMap,
    json['signup'],
    unknownValue: Signup.closed,
  ),
  contact: json['contact'] as String?,
);

Map<String, dynamic> _$HealthToJson(_Health instance) => <String, dynamic>{
  'ok': instance.ok,
  'signup': _$SignupEnumMap[instance.signup]!,
  'contact': instance.contact,
};

const _$SignupEnumMap = {
  Signup.open: 'open',
  Signup.invite: 'invite',
  Signup.closed: 'closed',
};

_SignedIn _$SignedInFromJson(Map<String, dynamic> json) => _SignedIn(
  username: json['username'] as String,
  token: json['token'] as String,
);

Map<String, dynamic> _$SignedInToJson(_SignedIn instance) => <String, dynamic>{
  'username': instance.username,
  'token': instance.token,
};

_Account _$AccountFromJson(Map<String, dynamic> json) => _Account(
  username: json['username'] as String,
  admin: json['admin'] as bool,
  email: json['email'] as String?,
  createdAt: json['createdAt'] as String?,
  invitesLeft: (json['invitesLeft'] as num?)?.toInt(),
);

Map<String, dynamic> _$AccountToJson(_Account instance) => <String, dynamic>{
  'username': instance.username,
  'admin': instance.admin,
  'email': instance.email,
  'createdAt': instance.createdAt,
  'invitesLeft': instance.invitesLeft,
};

_DeviceToken _$DeviceTokenFromJson(Map<String, dynamic> json) => _DeviceToken(
  id: (json['id'] as num).toInt(),
  name: json['name'] as String,
  createdAt: json['createdAt'] as String,
  lastUsedAt: json['lastUsedAt'] as String?,
);

Map<String, dynamic> _$DeviceTokenToJson(_DeviceToken instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'createdAt': instance.createdAt,
      'lastUsedAt': instance.lastUsedAt,
    };

_OpenSignIn _$OpenSignInFromJson(Map<String, dynamic> json) => _OpenSignIn(
  id: (json['id'] as num).toInt(),
  name: json['name'] as String,
  createdAt: json['createdAt'] as String,
  lastUsedAt: json['lastUsedAt'] as String?,
  current: json['current'] as bool? ?? false,
);

Map<String, dynamic> _$OpenSignInToJson(_OpenSignIn instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'createdAt': instance.createdAt,
      'lastUsedAt': instance.lastUsedAt,
      'current': instance.current,
    };

_Access _$AccessFromJson(Map<String, dynamic> json) => _Access(
  tokens:
      (json['tokens'] as List<dynamic>?)
          ?.map((e) => DeviceToken.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <DeviceToken>[],
  sessions:
      (json['sessions'] as List<dynamic>?)
          ?.map((e) => OpenSignIn.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <OpenSignIn>[],
);

Map<String, dynamic> _$AccessToJson(_Access instance) => <String, dynamic>{
  'tokens': instance.tokens,
  'sessions': instance.sessions,
};

_NewToken _$NewTokenFromJson(Map<String, dynamic> json) => _NewToken(
  id: (json['id'] as num).toInt(),
  name: json['name'] as String,
  token: json['token'] as String,
);

Map<String, dynamic> _$NewTokenToJson(_NewToken instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'token': instance.token,
};

_Invite _$InviteFromJson(Map<String, dynamic> json) => _Invite(
  id: (json['id'] as num).toInt(),
  createdAt: json['createdAt'] as String,
  used: json['used'] as bool,
  note: json['note'] as String?,
  by: json['by'] as String?,
  usedBy: json['usedBy'] as String?,
);

Map<String, dynamic> _$InviteToJson(_Invite instance) => <String, dynamic>{
  'id': instance.id,
  'createdAt': instance.createdAt,
  'used': instance.used,
  'note': instance.note,
  'by': instance.by,
  'usedBy': instance.usedBy,
};

_NewInvite _$NewInviteFromJson(Map<String, dynamic> json) =>
    _NewInvite(code: json['code'] as String, note: json['note'] as String?);

Map<String, dynamic> _$NewInviteToJson(_NewInvite instance) =>
    <String, dynamic>{'code': instance.code, 'note': instance.note};

_Person _$PersonFromJson(Map<String, dynamic> json) => _Person(
  username: json['username'] as String,
  createdAt: json['createdAt'] as String,
  lastActiveAt: json['lastActiveAt'] as String?,
  invitedBy: json['invitedBy'] as String?,
  invited: (json['invited'] as num?)?.toInt() ?? 0,
  suspended: json['suspended'] as bool? ?? false,
  admin: json['admin'] as bool? ?? false,
);

Map<String, dynamic> _$PersonToJson(_Person instance) => <String, dynamic>{
  'username': instance.username,
  'createdAt': instance.createdAt,
  'lastActiveAt': instance.lastActiveAt,
  'invitedBy': instance.invitedBy,
  'invited': instance.invited,
  'suspended': instance.suspended,
  'admin': instance.admin,
};
