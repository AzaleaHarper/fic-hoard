// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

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
  status: $enumDecode(
    _$ShelfEnumMap,
    json['status'],
    unknownValue: Shelf.toRead,
  ),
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
