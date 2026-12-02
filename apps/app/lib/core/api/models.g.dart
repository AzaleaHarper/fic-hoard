// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Health _$HealthFromJson(Map<String, dynamic> json) => _Health(
  ok: json['ok'] as bool,
  signup: $enumDecode(_$SignupEnumMap, json['signup']),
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

_Work _$WorkFromJson(Map<String, dynamic> json) => _Work(
  site: json['site'] as String,
  siteWorkId: json['siteWorkId'] as String,
  url: json['url'] as String,
  readUrl: json['readUrl'] as String,
  title: json['title'] as String,
  complete: json['complete'] as bool,
  chaptersPosted: (json['chaptersPosted'] as num?)?.toInt(),
  chaptersPlanned: (json['chaptersPlanned'] as num?)?.toInt(),
  words: (json['words'] as num?)?.toInt(),
  updatedAt: json['updatedAt'] as String?,
  observedAt: json['observedAt'] as String?,
  meta: json['meta'] as Map<String, dynamic>? ?? const <String, dynamic>{},
);

Map<String, dynamic> _$WorkToJson(_Work instance) => <String, dynamic>{
  'site': instance.site,
  'siteWorkId': instance.siteWorkId,
  'url': instance.url,
  'readUrl': instance.readUrl,
  'title': instance.title,
  'complete': instance.complete,
  'chaptersPosted': instance.chaptersPosted,
  'chaptersPlanned': instance.chaptersPlanned,
  'words': instance.words,
  'updatedAt': instance.updatedAt,
  'observedAt': instance.observedAt,
  'meta': instance.meta,
};

_Place _$PlaceFromJson(Map<String, dynamic> json) => _Place(
  chapter: (json['chapter'] as num).toInt(),
  fraction: (json['fraction'] as num).toDouble(),
  at: json['at'] as String,
);

Map<String, dynamic> _$PlaceToJson(_Place instance) => <String, dynamic>{
  'chapter': instance.chapter,
  'fraction': instance.fraction,
  'at': instance.at,
};

_Entry _$EntryFromJson(Map<String, dynamic> json) => _Entry(
  work: Work.fromJson(json['work'] as Map<String, dynamic>),
  status: $enumDecode(_$ShelfEnumMap, json['status']),
  lastChapter: (json['lastChapter'] as num).toInt(),
  unreadChapters: (json['unreadChapters'] as num).toInt(),
  newChapters: (json['newChapters'] as num).toInt(),
  newlyComplete: json['newlyComplete'] as bool,
  addedAt: json['addedAt'] as String,
  place: json['place'] == null
      ? null
      : Place.fromJson(json['place'] as Map<String, dynamic>),
  unreadWords: (json['unreadWords'] as num?)?.toInt(),
  newWords: (json['newWords'] as num?)?.toInt(),
  rating: (json['rating'] as num?)?.toInt(),
  note: json['note'] as String?,
  signal: $enumDecodeNullable(
    _$SteerEnumMap,
    json['signal'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  aspects:
      (json['aspects'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  startedAt: json['startedAt'] as String?,
  finishedAt: json['finishedAt'] as String?,
  progressAt: json['progressAt'] as String?,
);

Map<String, dynamic> _$EntryToJson(_Entry instance) => <String, dynamic>{
  'work': instance.work,
  'status': _$ShelfEnumMap[instance.status]!,
  'lastChapter': instance.lastChapter,
  'unreadChapters': instance.unreadChapters,
  'newChapters': instance.newChapters,
  'newlyComplete': instance.newlyComplete,
  'addedAt': instance.addedAt,
  'place': instance.place,
  'unreadWords': instance.unreadWords,
  'newWords': instance.newWords,
  'rating': instance.rating,
  'note': instance.note,
  'signal': _$SteerEnumMap[instance.signal],
  'aspects': instance.aspects,
  'startedAt': instance.startedAt,
  'finishedAt': instance.finishedAt,
  'progressAt': instance.progressAt,
};

const _$ShelfEnumMap = {
  Shelf.toRead: 'to_read',
  Shelf.reading: 'reading',
  Shelf.waiting: 'waiting',
  Shelf.finished: 'finished',
  Shelf.dropped: 'dropped',
};

const _$SteerEnumMap = {
  Steer.more: 'more',
  Steer.less: 'less',
  Steer.exclude: 'exclude',
};

_Steering _$SteeringFromJson(Map<String, dynamic> json) => _Steering(
  signal: $enumDecodeNullable(
    _$SteerEnumMap,
    json['signal'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  aspects:
      (json['aspects'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
);

Map<String, dynamic> _$SteeringToJson(_Steering instance) => <String, dynamic>{
  'signal': _$SteerEnumMap[instance.signal],
  'aspects': instance.aspects,
};

_Found _$FoundFromJson(Map<String, dynamic> json) => _Found(
  site: json['site'] as String,
  siteWorkId: json['siteWorkId'] as String,
  url: json['url'] as String,
  title: json['title'] as String,
  complete: json['complete'] as bool,
  chaptersPosted: (json['chaptersPosted'] as num?)?.toInt(),
  chaptersPlanned: (json['chaptersPlanned'] as num?)?.toInt(),
  words: (json['words'] as num?)?.toInt(),
  updatedAt: json['updatedAt'] as String?,
  meta: json['meta'] as Map<String, dynamic>? ?? const <String, dynamic>{},
  shelf: $enumDecodeNullable(
    _$ShelfEnumMap,
    json['shelf'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  signal: $enumDecodeNullable(
    _$SteerEnumMap,
    json['signal'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  aspects:
      (json['aspects'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  hidden: json['hidden'] as bool? ?? false,
);

Map<String, dynamic> _$FoundToJson(_Found instance) => <String, dynamic>{
  'site': instance.site,
  'siteWorkId': instance.siteWorkId,
  'url': instance.url,
  'title': instance.title,
  'complete': instance.complete,
  'chaptersPosted': instance.chaptersPosted,
  'chaptersPlanned': instance.chaptersPlanned,
  'words': instance.words,
  'updatedAt': instance.updatedAt,
  'meta': instance.meta,
  'shelf': _$ShelfEnumMap[instance.shelf],
  'signal': _$SteerEnumMap[instance.signal],
  'aspects': instance.aspects,
  'hidden': instance.hidden,
};

_Reason _$ReasonFromJson(Map<String, dynamic> json) => _Reason(
  kind: json['kind'] as String,
  tag: json['tag'] as String,
  because: json['because'] as String,
  explicit: json['explicit'] as bool? ?? false,
);

Map<String, dynamic> _$ReasonToJson(_Reason instance) => <String, dynamic>{
  'kind': instance.kind,
  'tag': instance.tag,
  'because': instance.because,
  'explicit': instance.explicit,
};

_Suggestion _$SuggestionFromJson(Map<String, dynamic> json) => _Suggestion(
  work: Found.fromJson(json['work'] as Map<String, dynamic>),
  reasons:
      (json['reasons'] as List<dynamic>?)
          ?.map((e) => Reason.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <Reason>[],
);

Map<String, dynamic> _$SuggestionToJson(_Suggestion instance) =>
    <String, dynamic>{'work': instance.work, 'reasons': instance.reasons};

_Suggestions _$SuggestionsFromJson(Map<String, dynamic> json) => _Suggestions(
  catalogue: (json['catalogue'] as num).toInt(),
  total: (json['total'] as num).toInt(),
  recommendations: (json['recommendations'] as List<dynamic>)
      .map((e) => Suggestion.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$SuggestionsToJson(_Suggestions instance) =>
    <String, dynamic>{
      'catalogue': instance.catalogue,
      'total': instance.total,
      'recommendations': instance.recommendations,
    };

_SearchPage _$SearchPageFromJson(Map<String, dynamic> json) => _SearchPage(
  total: (json['total'] as num).toInt(),
  inLibrary: (json['inLibrary'] as num).toInt(),
  works: (json['works'] as List<dynamic>)
      .map((e) => Found.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$SearchPageToJson(_SearchPage instance) =>
    <String, dynamic>{
      'total': instance.total,
      'inLibrary': instance.inLibrary,
      'works': instance.works,
    };

_Fandom _$FandomFromJson(Map<String, dynamic> json) => _Fandom(
  key: json['key'] as String,
  fandom: json['fandom'] as String,
  works: (json['works'] as num).toInt(),
);

Map<String, dynamic> _$FandomToJson(_Fandom instance) => <String, dynamic>{
  'key': instance.key,
  'fandom': instance.fandom,
  'works': instance.works,
};

_ImportPreview _$ImportPreviewFromJson(Map<String, dynamic> json) =>
    _ImportPreview(
      fresh: (json['new'] as List<dynamic>).map((e) => e as String).toList(),
      have: (json['have'] as List<dynamic>).map((e) => e as String).toList(),
      unsupportedCount: (json['unsupportedCount'] as num).toInt(),
      unsupported: (json['unsupported'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
    );

Map<String, dynamic> _$ImportPreviewToJson(_ImportPreview instance) =>
    <String, dynamic>{
      'new': instance.fresh,
      'have': instance.have,
      'unsupportedCount': instance.unsupportedCount,
      'unsupported': instance.unsupported,
    };

_ImportDone _$ImportDoneFromJson(Map<String, dynamic> json) => _ImportDone(
  added: (json['added'] as num).toInt(),
  already: (json['already'] as num).toInt(),
  unsupportedCount: (json['unsupportedCount'] as num).toInt(),
  unsupported: (json['unsupported'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
);

Map<String, dynamic> _$ImportDoneToJson(_ImportDone instance) =>
    <String, dynamic>{
      'added': instance.added,
      'already': instance.already,
      'unsupportedCount': instance.unsupportedCount,
      'unsupported': instance.unsupported,
    };
