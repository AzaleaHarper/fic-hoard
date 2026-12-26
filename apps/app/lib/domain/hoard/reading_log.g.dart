// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reading_log.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ReadingLog _$ReadingLogFromJson(Map<String, dynamic> json) => _ReadingLog(
  since: json['since'] as String,
  moves: (json['moves'] as List<dynamic>)
      .map((e) => Move.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$ReadingLogToJson(_ReadingLog instance) =>
    <String, dynamic>{'since': instance.since, 'moves': instance.moves};

_Move _$MoveFromJson(Map<String, dynamic> json) => _Move(
  site: json['site'] as String,
  siteWorkId: json['siteWorkId'] as String,
  at: json['at'] as String,
  fromChapter: (json['fromChapter'] as num).toInt(),
  toChapter: (json['toChapter'] as num).toInt(),
  client: json['client'] as String?,
);

Map<String, dynamic> _$MoveToJson(_Move instance) => <String, dynamic>{
  'site': instance.site,
  'siteWorkId': instance.siteWorkId,
  'at': instance.at,
  'fromChapter': instance.fromChapter,
  'toChapter': instance.toChapter,
  'client': instance.client,
};
